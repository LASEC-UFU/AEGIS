#pragma once
// ss_core.hpp — state-space identification core for the E-SS experiment
// (docs/architecture/17_PROPOSTA_ESPACO_DE_ESTADOS.md, experiments/ess/ESS_PREREG.md).
//
// Model (discrete time, inputs v = [u, 1]):
//   z = Cz x + Dz v                       (nz scalar channels, nz may be 0)
//   w_i = sum_{d=2..deg} beta(i,d-2) z_i^d (separable polynomial, no cross terms)
//   x+ = A x + B v + E w
//   y  = C x + D v + F w
// x(0) = x0 is a parameter. Fitting: Levenberg–Marquardt on the training
// free-run (simulation) squared error with exact forward sensitivities.
// Linear initialisation: high-order ARX (least squares) -> Markov parameters
// -> Ho–Kalman realisation (Hankel SVD, balanced split) -> output-error LM.
// Self-contained: no dependency on the AEGIS core.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <limits>
#include <random>
#include <string>
#include <vector>

namespace ss {

using Vec = std::vector<double>;

struct Mat {
    int r = 0, c = 0;
    Vec a;
    Mat() = default;
    Mat(int r_, int c_) : r(r_), c(c_), a(size_t(r_) * size_t(c_), 0.0) {}
    double& operator()(int i, int j) { return a[size_t(i) * c + j]; }
    double operator()(int i, int j) const { return a[size_t(i) * c + j]; }
};

/** Solves M x = b for symmetric positive definite M (copied); false if not PD. */
inline bool chol_solve(Mat M, Vec& b) {
    const int n = M.r;
    for (int j = 0; j < n; ++j) {
        double s = M(j, j);
        for (int k = 0; k < j; ++k) s -= M(j, k) * M(j, k);
        if (!(s > 0.0) || !std::isfinite(s)) return false;
        const double d = std::sqrt(s);
        M(j, j) = d;
        for (int i = j + 1; i < n; ++i) {
            double t = M(i, j);
            for (int k = 0; k < j; ++k) t -= M(i, k) * M(j, k);
            M(i, j) = t / d;
        }
    }
    for (int i = 0; i < n; ++i) {  // L y = b
        double t = b[i];
        for (int k = 0; k < i; ++k) t -= M(i, k) * b[k];
        b[i] = t / M(i, i);
    }
    for (int i = n - 1; i >= 0; --i) {  // L^T x = y
        double t = b[i];
        for (int k = i + 1; k < n; ++k) t -= M(k, i) * b[k];
        b[i] = t / M(i, i);
    }
    return true;
}

/** Least squares min ||X th - y|| via normal equations with a relative ridge. */
inline Vec lstsq(const Mat& X, const Vec& y, double rel_ridge = 1e-10) {
    const int n = X.c;
    Mat G(n, n);
    Vec g(n, 0.0);
    for (int k = 0; k < X.r; ++k) {
        for (int a = 0; a < n; ++a) {
            const double xa = X(k, a);
            if (xa == 0.0) continue;
            g[a] += xa * y[k];
            for (int b = a; b < n; ++b) G(a, b) += xa * X(k, b);
        }
    }
    double tr = 0.0;
    for (int a = 0; a < n; ++a) tr += G(a, a);
    const double ridge = rel_ridge * (tr / std::max(1, n)) + 1e-300;
    for (int a = 0; a < n; ++a) {
        G(a, a) += ridge;
        for (int b = 0; b < a; ++b) G(a, b) = G(b, a);
    }
    if (!chol_solve(G, g)) std::fill(g.begin(), g.end(), 0.0);
    return g;
}

/** Thin SVD by one-sided Jacobi (Hestenes): A (m x n, m >= n) = U diag(S) V^T,
 *  singular values sorted in decreasing order. */
inline void svd(const Mat& A, Mat& U, Vec& S, Mat& V) {
    const int m = A.r, n = A.c;
    U = A;
    V = Mat(n, n);
    for (int i = 0; i < n; ++i) V(i, i) = 1.0;
    for (int sweep = 0; sweep < 100; ++sweep) {
        double off = 0.0;
        for (int p = 0; p < n - 1; ++p) {
            for (int q = p + 1; q < n; ++q) {
                double al = 0, be = 0, ga = 0;
                for (int i = 0; i < m; ++i) {
                    al += U(i, p) * U(i, p);
                    be += U(i, q) * U(i, q);
                    ga += U(i, p) * U(i, q);
                }
                if (ga == 0.0 || std::abs(ga) <= 1e-15 * std::sqrt(al * be)) continue;
                off = std::max(off, std::abs(ga) / std::sqrt(al * be));
                const double zeta = (be - al) / (2.0 * ga);
                const double t = (zeta >= 0 ? 1.0 : -1.0) / (std::abs(zeta) + std::sqrt(1.0 + zeta * zeta));
                const double cs = 1.0 / std::sqrt(1.0 + t * t), sn = cs * t;
                for (int i = 0; i < m; ++i) {
                    const double up = U(i, p), uq = U(i, q);
                    U(i, p) = cs * up - sn * uq;
                    U(i, q) = sn * up + cs * uq;
                }
                for (int i = 0; i < n; ++i) {
                    const double vp = V(i, p), vq = V(i, q);
                    V(i, p) = cs * vp - sn * vq;
                    V(i, q) = sn * vp + cs * vq;
                }
            }
        }
        if (off < 1e-14) break;
    }
    S.assign(n, 0.0);
    for (int j = 0; j < n; ++j) {
        double s = 0;
        for (int i = 0; i < m; ++i) s += U(i, j) * U(i, j);
        S[j] = std::sqrt(s);
        if (S[j] > 0)
            for (int i = 0; i < m; ++i) U(i, j) /= S[j];
    }
    std::vector<int> idx(n);
    for (int j = 0; j < n; ++j) idx[j] = j;
    std::sort(idx.begin(), idx.end(), [&](int a, int b) { return S[a] > S[b]; });
    Mat U2(m, n), V2(n, n);
    Vec S2(n);
    for (int j = 0; j < n; ++j) {
        S2[j] = S[idx[j]];
        for (int i = 0; i < m; ++i) U2(i, j) = U(i, idx[j]);
        for (int i = 0; i < n; ++i) V2(i, j) = V(i, idx[j]);
    }
    U = U2; S = S2; V = V2;
}

/** Spectral radius estimate ||A^256||_F^(1/256) by normalised repeated squaring. */
inline double spectral_radius(const Mat& A) {
    const int n = A.r;
    Mat P = A;
    double L = 0.0;
    for (int t = 0; t < 8; ++t) {
        Mat Q(n, n);
        for (int i = 0; i < n; ++i)
            for (int k = 0; k < n; ++k) {
                const double pik = P(i, k);
                if (pik == 0.0) continue;
                for (int j = 0; j < n; ++j) Q(i, j) += pik * P(k, j);
            }
        double s = 0;
        for (double v : Q.a) s += v * v;
        s = std::sqrt(s);
        if (!(s > 0.0) || !std::isfinite(s)) return s == 0.0 ? 0.0 : std::numeric_limits<double>::infinity();
        for (double& v : Q.a) v /= s;
        L = 2.0 * L + std::log(s);
        P = Q;
    }
    return std::exp(L / 256.0);
}

/** A5: certified bound rho(A) < r. Gelfand: rho(A) <= ||A^m||^(1/m) for every m, so a
 *  Frobenius norm ||(A/r)^(2^t)||_F < 1 for some t <= 20 certifies rho(A) < r (sufficient,
 *  conservative only for strongly non-normal A). Normalised repeated squaring. */
inline bool certify_rho(const Mat& A, double r) {
    const int n = A.r;
    Mat P = A;
    for (double& v : P.a) v /= r;
    double L = 0.0;  // log of the factor removed so far: (A/r)^(2^t) = exp(L) * P
    for (int t = 0; t <= 20; ++t) {
        double s = 0;
        for (double v : P.a) s += v * v;
        s = std::sqrt(s);
        if (!std::isfinite(s)) return false;
        if (s == 0.0) return true;
        if (L + std::log(s) < 0.0) return true;
        for (double& v : P.a) v /= s;
        L += std::log(s);
        Mat Q(n, n);
        for (int i = 0; i < n; ++i)
            for (int k = 0; k < n; ++k) {
                const double pik = P(i, k);
                if (pik == 0.0) continue;
                for (int j = 0; j < n; ++j) Q(i, j) += pik * P(k, j);
            }
        P = Q;
        L *= 2.0;
    }
    return false;
}

/** A5: when > 0, Levenberg–Marquardt accepts a step only if certify_rho(A, g_rho_max).
 *  0 (default) = off, identical behaviour to the gate-2/A4 binaries. */
inline double g_rho_max = 0.0;
inline bool rho_ok(const Mat& A) { return g_rho_max <= 0.0 || certify_rho(A, g_rho_max); }
/** A5 (second variant, after the development finding that rejecting LM steps stalls the
 *  WH optimisation): when > 0, a checkpoint is admissible only if certify_rho(A, g_rho_sel).
 *  The optimisation itself is unconstrained. 0 (default) = off. */
inline double g_rho_sel = 0.0;

constexpr int kNu = 2;  // inputs v = [u, 1]

struct Model {
    int nx = 0, nz = 0, deg = 3;
    Mat A, B, C, D, E, F, Cz, Dz, beta;
    Vec x0;

    void init_shapes(int nx_, int nz_, int deg_) {
        nx = nx_; nz = nz_; deg = std::max(2, deg_);
        A = Mat(nx, nx); B = Mat(nx, kNu); C = Mat(1, nx); D = Mat(1, kNu);
        E = Mat(nx, nz); F = Mat(1, nz); Cz = Mat(nz, nx); Dz = Mat(nz, kNu);
        beta = Mat(nz, deg - 1);
        x0.assign(nx, 0.0);
    }
    int nparams() const {
        return nx * nx + nx * kNu + nx + kNu + nx + nx * nz + nz + nz * nx + nz * kNu + nz * (deg - 1);
    }
    template <class Fn> void for_each(Fn f) {  // canonical parameter order
        for (double& v : A.a) f(v);
        for (double& v : B.a) f(v);
        for (double& v : C.a) f(v);
        for (double& v : D.a) f(v);
        for (double& v : x0) f(v);
        for (double& v : E.a) f(v);
        for (double& v : F.a) f(v);
        for (double& v : Cz.a) f(v);
        for (double& v : Dz.a) f(v);
        for (double& v : beta.a) f(v);
    }
    Vec pack() const {
        Vec t;
        const_cast<Model*>(this)->for_each([&](double& v) { t.push_back(v); });
        return t;
    }
    void unpack(const Vec& t) {
        size_t i = 0;
        for_each([&](double& v) { v = t[i++]; });
    }
    // Offsets of the parameter blocks (same order as for_each).
    int oA() const { return 0; }
    int oB() const { return oA() + nx * nx; }
    int oC() const { return oB() + nx * kNu; }
    int oD() const { return oC() + nx; }
    int oX0() const { return oD() + kNu; }
    int oE() const { return oX0() + nx; }
    int oF() const { return oE() + nx * nz; }
    int oCz() const { return oF() + nz; }
    int oDz() const { return oCz() + nz * nx; }
    int oBeta() const { return oDz() + nz * kNu; }
};

struct Data {
    Vec u, y;  // normalised
    int n() const { return int(u.size()); }
};

/** Normal-equation accumulators of one simulation. */
struct Accum {
    Mat G;  // J^T J (upper triangle filled, then mirrored)
    Vec g;  // J^T r
    double sse = 0.0;
    int count = 0;
};

constexpr double kStateBound = 1e8;

/**
 * Simulates the model over rows [0, n_sim). Writes yhat (size n_sim) when given.
 * When acc is given, accumulates J^T J, J^T r and the SSE over rows [k_from, k_to)
 * against d.y using exact forward sensitivities. When jac is given (tests),
 * stores the full Jacobian rows for [k_from, k_to). Returns false on divergence.
 */
inline bool simulate(const Model& m, const Data& d, int n_sim, Vec* yhat, int k_from, int k_to,
                     Accum* acc, Mat* jac = nullptr) {
    const int nx = m.nx, nz = m.nz, nd = m.deg - 1;
    const bool sens = acc != nullptr || jac != nullptr;
    const int p = sens ? m.nparams() : 0;
    Vec x = m.x0, xn(nx), z(nz), w(nz), wp(nz), v(kNu);
    Mat S, Sn, dz, dw;
    Vec dy;
    if (sens) {
        S = Mat(nx, p); Sn = Mat(nx, p); dz = Mat(nz, p); dw = Mat(nz, p); dy.assign(p, 0.0);
        for (int i = 0; i < nx; ++i) S(i, m.oX0() + i) = 1.0;
        if (acc) { acc->G = Mat(p, p); acc->g.assign(p, 0.0); acc->sse = 0; acc->count = 0; }
        if (jac) *jac = Mat(std::max(0, k_to - k_from), p);
    }
    if (yhat) yhat->assign(n_sim, 0.0);
    for (int k = 0; k < n_sim; ++k) {
        v[0] = d.u[k]; v[1] = 1.0;
        // z and w
        for (int i = 0; i < nz; ++i) {
            double s = 0;
            for (int j = 0; j < nx; ++j) s += m.Cz(i, j) * x[j];
            for (int q = 0; q < kNu; ++q) s += m.Dz(i, q) * v[q];
            z[i] = s;
            double wi = 0, wpi = 0, zp = z[i];  // zp = z^(d-1)
            for (int dd = 0; dd < nd; ++dd) {
                const int deg = dd + 2;
                wpi += deg * m.beta(i, dd) * zp;
                zp *= z[i];
                wi += m.beta(i, dd) * zp;
            }
            w[i] = wi; wp[i] = wpi;
        }
        // output
        double yk = 0;
        for (int j = 0; j < nx; ++j) yk += m.C(0, j) * x[j];
        for (int q = 0; q < kNu; ++q) yk += m.D(0, q) * v[q];
        for (int i = 0; i < nz; ++i) yk += m.F(0, i) * w[i];
        if (!std::isfinite(yk)) return false;
        if (yhat) (*yhat)[k] = yk;
        const bool score = k >= k_from && k < k_to;
        if (sens) {
            // dz, dw
            for (int i = 0; i < nz; ++i) {
                for (int c = 0; c < p; ++c) {
                    double s = 0;
                    for (int j = 0; j < nx; ++j) s += m.Cz(i, j) * S(j, c);
                    dz(i, c) = s;
                }
                for (int j = 0; j < nx; ++j) dz(i, m.oCz() + i * nx + j) += x[j];
                for (int q = 0; q < kNu; ++q) dz(i, m.oDz() + i * kNu + q) += v[q];
                for (int c = 0; c < p; ++c) dw(i, c) = wp[i] * dz(i, c);
                double zp = z[i] * z[i];
                for (int dd = 0; dd < nd; ++dd) { dw(i, m.oBeta() + i * nd + dd) += zp; zp *= z[i]; }
            }
            if (score) {
                for (int c = 0; c < p; ++c) {
                    double s = 0;
                    for (int j = 0; j < nx; ++j) s += m.C(0, j) * S(j, c);
                    for (int i = 0; i < nz; ++i) s += m.F(0, i) * dw(i, c);
                    dy[c] = s;
                }
                for (int j = 0; j < nx; ++j) dy[m.oC() + j] += x[j];
                for (int q = 0; q < kNu; ++q) dy[m.oD() + q] += v[q];
                for (int i = 0; i < nz; ++i) dy[m.oF() + i] += w[i];
                const double r = yk - d.y[k];
                if (acc) {
                    acc->sse += r * r; acc->count++;
                    for (int a = 0; a < p; ++a) {
                        const double ja = dy[a];
                        if (ja == 0.0) continue;
                        acc->g[a] += ja * r;
                        double* row = &acc->G.a[size_t(a) * p];
                        for (int b = a; b < p; ++b) row[b] += ja * dy[b];
                    }
                }
                if (jac) for (int c = 0; c < p; ++c) (*jac)(k - k_from, c) = dy[c];
            }
            // S+ = A S + E dw + direct
            for (int i = 0; i < nx; ++i) {
                for (int c = 0; c < p; ++c) {
                    double s = 0;
                    for (int j = 0; j < nx; ++j) s += m.A(i, j) * S(j, c);
                    for (int l = 0; l < nz; ++l) s += m.E(i, l) * dw(l, c);
                    Sn(i, c) = s;
                }
                for (int j = 0; j < nx; ++j) Sn(i, m.oA() + i * nx + j) += x[j];
                for (int q = 0; q < kNu; ++q) Sn(i, m.oB() + i * kNu + q) += v[q];
                for (int l = 0; l < nz; ++l) Sn(i, m.oE() + i * nz + l) += w[l];
            }
            std::swap(S, Sn);
        } else if (score && acc == nullptr) {
            // nothing
        }
        // state update
        for (int i = 0; i < nx; ++i) {
            double s = 0;
            for (int j = 0; j < nx; ++j) s += m.A(i, j) * x[j];
            for (int q = 0; q < kNu; ++q) s += m.B(i, q) * v[q];
            for (int l = 0; l < nz; ++l) s += m.E(i, l) * w[l];
            if (!std::isfinite(s) || std::abs(s) > kStateBound) return false;
            xn[i] = s;
        }
        std::swap(x, xn);
    }
    if (acc) {
        for (int a = 0; a < p; ++a)
            for (int b = 0; b < a; ++b) acc->G(a, b) = acc->G(b, a);
    }
    return true;
}

/** Mean squared simulation error over [k_from, k_to); +inf on divergence. */
inline double mse(const Model& m, const Data& d, int k_from, int k_to) {
    Vec yh;
    if (!simulate(m, d, k_to, &yh, k_from, k_to, nullptr)) return std::numeric_limits<double>::infinity();
    double s = 0;
    for (int k = k_from; k < k_to; ++k) { const double r = yh[k] - d.y[k]; s += r * r; }
    return s / std::max(1, k_to - k_from);
}

struct LmResult {
    double mse0 = 0, mse = 0;
    int iterations = 0, accepted = 0;
    std::string status;
};

/** Levenberg–Marquardt on the free-run MSE over [k_from, k_to). */
inline LmResult lm_fit(Model& m, const Data& d, int k_from, int k_to, int max_iter) {
    LmResult res;
    double cost = mse(m, d, k_from, k_to);
    res.mse0 = cost;
    if (!std::isfinite(cost)) { res.mse = cost; res.status = "diverged_at_start"; return res; }
    double lambda = 1e-3;
    int small = 0;
    res.status = "max_iter";
    for (int it = 0; it < max_iter; ++it) {
        res.iterations = it + 1;
        Accum acc;
        if (!simulate(m, d, k_to, nullptr, k_from, k_to, &acc)) { res.status = "diverged"; break; }
        const int p = acc.G.r;
        double maxdiag = 0;
        for (int a = 0; a < p; ++a) maxdiag = std::max(maxdiag, acc.G(a, a));
        const Vec theta = m.pack();
        bool accepted = false;
        while (lambda < 1e12) {
            Mat H = acc.G;
            for (int a = 0; a < p; ++a) H(a, a) += lambda * (acc.G(a, a) + 1e-9 * maxdiag + 1e-300);
            Vec step(p);
            for (int a = 0; a < p; ++a) step[a] = -acc.g[a];
            if (!chol_solve(H, step)) { lambda *= 4; continue; }
            Vec t2(p);
            for (int a = 0; a < p; ++a) t2[a] = theta[a] + step[a];
            m.unpack(t2);
            const double c2 = mse(m, d, k_from, k_to);
            if (std::isfinite(c2) && c2 < cost && rho_ok(m.A)) {
                const double rel = (cost - c2) / cost;
                cost = c2;
                lambda = std::max(lambda / 3.0, 1e-12);
                accepted = true;
                res.accepted++;
                small = rel < 1e-9 ? small + 1 : 0;
                break;
            }
            m.unpack(theta);
            lambda *= 4;
        }
        if (!accepted) { res.status = "lambda_max"; break; }
        if (small >= 5) { res.status = "converged"; break; }
    }
    res.mse = cost;
    return res;
}

/**
 * Linear initialisation of order nx from training rows [0, train_end):
 * ARX(n_arx, n_arx) with intercept by least squares, Markov parameters of its
 * u->y impulse response, Ho–Kalman realisation from a (hank x hank) Hankel
 * matrix, balanced split of the singular values. Stabilised by scaling A if its
 * spectral radius estimate exceeds 0.999.
 */
inline Model init_linear(const Data& d, int train_end, int nx, int n_arx, int hank) {
    const int n = n_arx;
    const int rows = train_end - n;
    Mat X(rows, 2 * n + 2);
    Vec y(rows);
    for (int k = n; k < train_end; ++k) {
        const int r = k - n;
        for (int i = 1; i <= n; ++i) X(r, i - 1) = d.y[k - i];
        for (int j = 0; j <= n; ++j) X(r, n + j) = d.u[k - j];
        X(r, 2 * n + 1) = 1.0;
        y[r] = d.y[k];
    }
    const Vec th = lstsq(X, y);
    // impulse response h_k of the u->y part
    const int L = 2 * hank + 1;
    Vec h(L + 1, 0.0);
    for (int k = 0; k <= L; ++k) {
        double s = (k <= n) ? th[n + k] : 0.0;
        for (int i = 1; i <= n && i <= k; ++i) s += th[i - 1] * h[k - i];
        h[k] = s;
    }
    Mat H(hank, hank);
    for (int i = 0; i < hank; ++i)
        for (int j = 0; j < hank; ++j) H(i, j) = h[i + j + 1];
    Mat U, V;
    Vec S;
    svd(H, U, S, V);
    Model m;
    m.init_shapes(nx, 0, 3);
    Mat O(hank, nx), R(nx, hank);
    for (int j = 0; j < nx; ++j) {
        const double s = std::sqrt(std::max(S[j], 0.0));
        for (int i = 0; i < hank; ++i) { O(i, j) = U(i, j) * s; R(j, i) = V(i, j) * s; }
    }
    for (int j = 0; j < nx; ++j) { m.C(0, j) = O(0, j); m.B(j, 0) = R(j, 0); }
    m.D(0, 0) = h[0];
    // A from O_up A = O_down, column by column
    Mat Oup(hank - 1, nx);
    for (int i = 0; i + 1 < hank; ++i)
        for (int j = 0; j < nx; ++j) Oup(i, j) = O(i, j);
    for (int col = 0; col < nx; ++col) {
        Vec rhs(hank - 1);
        for (int i = 0; i + 1 < hank; ++i) rhs[i] = O(i + 1, col);
        const Vec a = lstsq(Oup, rhs, 1e-12);
        for (int j = 0; j < nx; ++j) m.A(j, col) = a[j];
    }
    const double rho = spectral_radius(m.A);
    if (std::isfinite(rho) && rho > 0.999)
        for (double& v : m.A.a) v *= 0.999 / rho;
    // intercept: steady-state gain of the ARX constant term through D(0,1)
    double asum = 0;
    for (int i = 0; i < n; ++i) asum += th[i];
    if (std::abs(1.0 - asum) > 1e-6) m.D(0, 1) = th[2 * n + 1] / (1.0 - asum);
    return m;
}

/** Extends a linear model with nz polynomial channels (beta = 0, so the model is
 *  unchanged at start). Cz, Dz(u) ~ N(0,1) rescaled so each z_i has unit standard
 *  deviation on the training simulation; E ~ N(0, e_scale^2), F ~ N(0, e_scale^2). */
inline Model add_nonlinear(const Model& lin, const Data& d, int train_end, int nz, int deg,
                           std::uint64_t seed, double e_scale = 0.1) {
    Model m;
    m.init_shapes(lin.nx, nz, deg);
    m.A = lin.A; m.B = lin.B; m.C = lin.C; m.D = lin.D; m.x0 = lin.x0;
    std::mt19937_64 rng(seed);
    std::normal_distribution<double> N01(0.0, 1.0);
    for (int i = 0; i < nz; ++i) {
        for (int j = 0; j < lin.nx; ++j) m.Cz(i, j) = N01(rng);
        m.Dz(i, 0) = N01(rng);
    }
    for (double& v : m.E.a) v = e_scale * N01(rng);
    for (double& v : m.F.a) v = e_scale * N01(rng);
    // rescale z channels to unit std on the training simulation (beta = 0 => linear states)
    Vec xs;
    {
        Model probe = m;
        // simulate states: reuse simulate with z as output channel per i
        for (int i = 0; i < nz; ++i) {
            Model pz;
            pz.init_shapes(lin.nx, 0, 3);
            pz.A = lin.A; pz.B = lin.B; pz.x0 = lin.x0;
            for (int j = 0; j < lin.nx; ++j) pz.C(0, j) = m.Cz(i, j);
            for (int q = 0; q < kNu; ++q) pz.D(0, q) = m.Dz(i, q);
            Vec zh;
            if (!simulate(pz, d, train_end, &zh, 0, 0, nullptr)) continue;
            double mu = 0, s2 = 0;
            for (int k = 0; k < train_end; ++k) mu += zh[k];
            mu /= train_end;
            for (int k = 0; k < train_end; ++k) s2 += (zh[k] - mu) * (zh[k] - mu);
            const double sd = std::sqrt(s2 / train_end);
            if (sd > 0) {
                for (int j = 0; j < lin.nx; ++j) m.Cz(i, j) /= sd;
                m.Dz(i, 0) /= sd;
                m.Dz(i, 1) = -mu / sd;  // centre z
            }
        }
        (void)probe;
    }
    return m;
}

}  // namespace ss
