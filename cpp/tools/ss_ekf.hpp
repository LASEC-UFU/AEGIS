#pragma once
// ss_ekf.hpp — A9: process-noise model for the symbolic NL-LFR (AEGIS-SS), keeping the real-exponent terms.
//
// Stochastic model (normalised data, inputs v = [u, 1], signals s = [z, u]):
//   xn+ = An xn + e1 e_k ,                 e_k ~ N(0, 1)   coloured noise with its own dynamics (order nn)
//   z   = Cz x + Dz v + Cn xn                                noise added to z, i.e. BEFORE the nonlinearity
//   x+  = A x + B v + E g(s) ,   y = C x + D v + F g(s) + r_k ,   r_k ~ N(0, 1)
// (the structure of the benchmark: filtered noise entering between the first LTI block and f).
// The system matrices do not have to absorb the noise colour; the noise-free model (xn = 0) is the
// one evaluated on the test sets. The overall noise scale is concentrated out (measurement variance
// fixed at 1, Cn relative to it); concentrated negative log-likelihood
//   V = N log( (1/N) sum eps_k^2 / S_k ) + sum log S_k ,
// innovations eps_k and variances S_k from an extended Kalman filter on the augmented state [x; xn]
// (g linearised at the predicted / filtered state). V is minimised by Levenberg–Marquardt on
//   r_k = eps_k / sqrt(S_k) * exp( (1/2N) sum log S_j ) ,
// with a forward finite-difference Jacobian (columns in parallel threads; deterministic).
// Parameters: every model parameter (A, B, C, D, x0, E, F, Cz, Dz, theta), An, Cn, and — the AEGIS-SS
// differential — the NON-INTEGER exponents of the symbolic terms, each kept inside the open interval
// between its neighbouring integers (the hybrid power changes formula at integers, ss_sym.hpp).
// Accepted iterates are checkpointed; the model kept is the checkpoint with the lowest concentrated
// NLL on validation (same filter over [0, ve)) among admissible ones (certified rho(A) when
// g_rho_sel > 0, as for every final model). Every accepted step keeps rho(An) certified < 0.999.
#include "ss_sym.hpp"

#include <functional>
#include <thread>

namespace ss {

/** A9 options: hybrid criterion (output-error simulation residuals stacked with the ML residuals,
 *  weight w relative to the initial costs) and checkpoint choice by validation simulation (V_A). */
inline double g_ml_oe_w = 0.0, g_ml_oe_c = 0.0;
inline bool g_ml_select_sim = false;
// A9 v4 (--ml-select-file): checkpoint chosen by an external noise-free score (lower = better), e.g. the
// simulation RMSE on the period-averaged swept sine (seal 4); takes precedence over the two choices above.
inline std::function<double(const SModel&)> g_ml_select_fn;

struct ExpRef { int c = 0, t = 0, f = 0; double lo = 0, hi = 0; };

/** Non-integer exponents of the symbolic terms (integer ones stay fixed: dense polynomial = none). */
inline std::vector<ExpRef> real_exponents(const SModel& m) {
    std::vector<ExpRef> ex;
    for (int c = 0; c < int(m.g.size()); ++c)
        for (int t = 0; t < int(m.g[c].t.size()); ++t)
            for (int f = 0; f < int(m.g[c].t[t].f.size()); ++f) {
                const double p = m.g[c].t[t].f[f].p;
                int n;
                if (int_exp(p, &n)) continue;
                const double fl = std::floor(p);
                ex.push_back({c, t, f, fl + 0.02, fl + 0.98});
            }
    return ex;
}

/** Noise model: xn+ = An xn + e1 e, z += Cn xn. */
struct Noise {
    int nn = 0;
    Mat An, Cn;  // nn x nn, nz x nn
};

inline Vec ml_pack(const SModel& m, const Noise& q, const std::vector<ExpRef>& ex) {
    Vec t = m.pack();
    t.insert(t.end(), q.An.a.begin(), q.An.a.end());
    t.insert(t.end(), q.Cn.a.begin(), q.Cn.a.end());
    for (const auto& e : ex) t.push_back(m.g[e.c].t[e.t].f[e.f].p);
    return t;
}

inline void ml_unpack(SModel& m, Noise& q, const std::vector<ExpRef>& ex, const Vec& t) {
    size_t i = size_t(m.nparams());
    m.unpack(Vec(t.begin(), t.begin() + long(i)));
    for (double& v : q.An.a) v = t[i++];
    for (double& v : q.Cn.a) v = t[i++];
    for (const auto& e : ex) m.g[e.c].t[e.t].f[e.f].p = std::clamp(t[i++], e.lo, e.hi);
}

/** w = g(s) and dw/dz (nz x nz); false on a non-finite value or a small denominator. */
inline bool g_eval(const SModel& m, const double* s, double* w, Mat& Jz) {
    const int nz = m.nz, ns = m.ns();
    double gt[16], gN[16], gD[16];
    int th = 0;
    for (int i = 0; i < nz; ++i) {
        double N = 0, Dn = 1.0;
        for (int j = 0; j < ns; ++j) gN[j] = gD[j] = 0.0;
        for (const auto& t : m.g[i].t) {
            const double c = m.theta[th++], v = term_eval(t, s, ns, gt);
            (t.den ? Dn : N) += c * v;
            double* gg = t.den ? gD : gN;
            for (int j = 0; j < ns; ++j) gg[j] += c * gt[j];
        }
        if (!std::isfinite(N) || !std::isfinite(Dn) || std::abs(Dn) < kMinDen) return false;
        w[i] = N / Dn;
        for (int j = 0; j < nz; ++j) Jz(i, j) = (gN[j] * Dn - N * gD[j]) / (Dn * Dn);
    }
    return true;
}

/** EKF on [x; xn] over [0, n); for k in [k_from, k_to) writes eps_k / sqrt(S_k) to res (if not null)
 *  and accumulates sum log S_k and sum eps_k^2 / S_k. False on divergence. */
inline bool ekf_pass(const SModel& m, const Noise& q, const Data& d, int n, int k_from, int k_to, double* res,
                     double& slog, double& se2) {
    const int nx = m.nx, nz = m.nz, ns = m.ns(), nn = q.nn, na = nx + nn;
    slog = 0; se2 = 0;
    Vec x(na, 0.0), xu(na), xn(na), PH(na), H(na), w(nz), s(ns);
    for (int i = 0; i < nx; ++i) x[i] = m.x0[i];
    Mat P(na, na), Pu(na, na), Fk(na, na), T(na, na), Jz(nz, nz), M(nz, na);
    double v[kNu];
    // z-map of the augmented state: M = [Cz, Cn]
    for (int i = 0; i < nz; ++i) {
        for (int j = 0; j < nx; ++j) M(i, j) = m.Cz(i, j);
        for (int j = 0; j < nn; ++j) M(i, nx + j) = q.Cn(i, j);
    }
    auto signals = [&](const Vec& xx, int k) {
        v[0] = d.u[k]; v[1] = 1.0;
        for (int i = 0; i < nz; ++i) {
            double a = 0;
            for (int j = 0; j < na; ++j) a += M(i, j) * xx[j];
            for (int c = 0; c < kNu; ++c) a += m.Dz(i, c) * v[c];
            s[i] = a;
        }
        s[nz] = d.u[k];
    };
    for (int k = 0; k < n; ++k) {
        // measurement update at the predicted state
        signals(x, k);
        if (!g_eval(m, s.data(), w.data(), Jz)) return false;
        double yh = 0;
        for (int j = 0; j < nx; ++j) yh += m.C(0, j) * x[j];
        for (int c = 0; c < kNu; ++c) yh += m.D(0, c) * v[c];
        for (int i = 0; i < nz; ++i) yh += m.F(0, i) * w[i];
        double FJ[16];
        for (int i = 0; i < nz; ++i) { double a = 0; for (int l = 0; l < nz; ++l) a += m.F(0, l) * Jz(l, i); FJ[i] = a; }
        for (int j = 0; j < na; ++j) {
            double a = j < nx ? m.C(0, j) : 0.0;
            for (int i = 0; i < nz; ++i) a += FJ[i] * M(i, j);
            H[j] = a;
        }
        double S = 1.0;
        for (int i = 0; i < na; ++i) {
            double a = 0;
            for (int j = 0; j < na; ++j) a += P(i, j) * H[j];
            PH[i] = a;
            S += H[i] * a;
        }
        const double eps = d.y[k] - yh;
        if (!std::isfinite(S) || !std::isfinite(eps) || S <= 0.0) return false;
        if (k >= k_from && k < k_to) {
            const double e = eps / std::sqrt(S);
            if (res) res[k - k_from] = e;
            slog += std::log(S);
            se2 += e * e;
        }
        for (int i = 0; i < na; ++i) xu[i] = x[i] + PH[i] / S * eps;
        for (int i = 0; i < na; ++i)
            for (int j = 0; j < na; ++j) Pu(i, j) = P(i, j) - PH[i] * PH[j] / S;
        // time update at the filtered state
        signals(xu, k);
        if (!g_eval(m, s.data(), w.data(), Jz)) return false;
        for (int i = 0; i < nx; ++i) {
            double a = 0;
            for (int j = 0; j < nx; ++j) a += m.A(i, j) * xu[j];
            for (int c = 0; c < kNu; ++c) a += m.B(i, c) * v[c];
            for (int l = 0; l < nz; ++l) a += m.E(i, l) * w[l];
            if (!std::isfinite(a) || std::abs(a) > kStateBound) return false;
            xn[i] = a;
            double EJ[16];
            for (int l = 0; l < nz; ++l) { double b = 0; for (int c = 0; c < nz; ++c) b += m.E(i, c) * Jz(c, l); EJ[l] = b; }
            for (int j = 0; j < na; ++j) {
                double f = j < nx ? m.A(i, j) : 0.0;
                for (int l = 0; l < nz; ++l) f += EJ[l] * M(l, j);
                Fk(i, j) = f;
            }
        }
        for (int i = 0; i < nn; ++i) {
            double a = 0;
            for (int j = 0; j < nn; ++j) a += q.An(i, j) * xu[nx + j];
            xn[nx + i] = a;
            for (int j = 0; j < na; ++j) Fk(nx + i, j) = j < nx ? 0.0 : q.An(i, j - nx);
        }
        for (int i = 0; i < na; ++i)  // T = Fk Pu
            for (int j = 0; j < na; ++j) { double a = 0; for (int l = 0; l < na; ++l) a += Fk(i, l) * Pu(l, j); T(i, j) = a; }
        for (int i = 0; i < na; ++i)  // P = T Fk' + e1 e1' (noise state 0)
            for (int j = i; j < na; ++j) {
                double a = (nn > 0 && i == nx && j == nx) ? 1.0 : 0.0;
                for (int l = 0; l < na; ++l) a += T(i, l) * Fk(j, l);
                P(i, j) = P(j, i) = a;
            }
        if (!std::isfinite(P(0, 0)) || std::abs(P(0, 0)) > kStateBound) return false;
        std::swap(x, xn);
    }
    return true;
}

/** Concentrated residuals over [k0, k1) (filter run from 0); false on divergence. */
inline bool ml_resid(const SModel& base, const Noise& q0, const std::vector<ExpRef>& ex, const Vec& t, const Data& d,
                     int k0, int k1, Vec& r) {
    SModel m = base;
    Noise q = q0;
    ml_unpack(m, q, ex, t);
    r.assign(size_t(k1 - k0), 0.0);
    double sl, se;
    if (!ekf_pass(m, q, d, k1, k0, k1, r.data(), sl, se)) return false;
    const double c = std::exp(sl / (2.0 * (k1 - k0)));
    for (double& v : r) v *= c;
    if (g_ml_oe_c > 0.0) {  // hybrid: append the noise-free simulation residuals
        Vec yh;
        if (!ssimulate(m, d, k1, &yh, 0, 0, nullptr)) return false;
        for (int k = k0; k < k1; ++k) r.push_back((yh[size_t(k)] - d.y[size_t(k)]) * g_ml_oe_c);
    }
    return std::isfinite(c);
}

/** Concentrated NLL per sample over [k0, k1); +inf on divergence. */
inline double ml_nll(const SModel& m, const Noise& q, const Data& d, int k0, int k1) {
    double sl, se;
    if (!ekf_pass(m, q, d, k1, k0, k1, nullptr, sl, se)) return std::numeric_limits<double>::infinity();
    const int n = k1 - k0;
    return std::log(se / n) + sl / n;
}

struct MlResult {
    int iterations = 0, checkpoint = -1, checkpoints = 0;
    std::string status = "max_iter";
    double nll_train0 = NAN, nll_train = NAN, nll_val0 = NAN, nll_val = NAN, cn_scale = NAN;
    Noise noise;
    std::vector<double> sel_trace;  // external score of each checkpoint (v4), checkpoint 0 = starting model
};

/** Fits the noise model jointly with the NL-LFR (and its real exponents) on [0, te); keeps the
 *  checkpoint with the lowest validation NLL on [te, ve). m is replaced by the kept model. */
inline MlResult ml_fit(SModel& m, const Data& d, int te, int ve, int iters, int threads, bool fit_exp, int nn) {
    MlResult res;
    const int nz = m.nz;
    const std::vector<ExpRef> ex = fit_exp ? real_exponents(m) : std::vector<ExpRef>{};
    Noise q;
    q.nn = nn; q.An = Mat(nn, nn); q.Cn = Mat(nz, nn);
    for (int i = 0; i < nn; ++i) q.An(i, i) = 0.5;
    for (int i = 1; i < nn; ++i) q.An(i, i - 1) = 0.25;  // chain: the noise state 0 drives the next ones
    Noise q0 = q;  // zero noise (Cn = 0): the output-error model seen by the filter
    res.nll_train0 = ml_nll(m, q0, d, 0, te);
    res.nll_val0 = ml_nll(m, q0, d, te, ve);
    // initial noise gain: coarse search on the training NLL, Cn(:, 0) = sc
    double best = std::numeric_limits<double>::infinity(), bsc = 0.0;
    for (double sc : {0.0, 0.01, 0.03, 0.1, 0.3, 1.0, 3.0, 10.0, 30.0, 100.0}) {
        Noise qq = q;
        for (int i = 0; i < nz; ++i) qq.Cn(i, 0) = sc;
        const double v = ml_nll(m, qq, d, 0, te);
        if (v < best) { best = v; bsc = sc; }
    }
    res.cn_scale = bsc;
    for (int i = 0; i < nz; ++i) q.Cn(i, 0) = bsc;
    Vec t = ml_pack(m, q, ex);
    const int p = int(t.size());
    Vec r0;
    g_ml_oe_c = 0.0;
    if (!ml_resid(m, q, ex, t, d, 0, te, r0)) { res.status = "diverged_at_start"; return res; }
    if (g_ml_oe_w > 0.0) {  // hybrid weight: w x (initial ML cost / initial output-error cost)
        double cm = 0, co = 0;
        for (double v : r0) cm += v * v;
        Vec yh;
        if (!ssimulate(m, d, te, &yh, 0, 0, nullptr)) { res.status = "diverged_at_start"; return res; }
        for (int k = 0; k < te; ++k) co += (yh[size_t(k)] - d.y[size_t(k)]) * (yh[size_t(k)] - d.y[size_t(k)]);
        g_ml_oe_c = std::sqrt(g_ml_oe_w * cm / co);
        if (!ml_resid(m, q, ex, t, d, 0, te, r0)) { res.status = "diverged_at_start"; return res; }
    }
    const int N = int(r0.size());
    double cost = 0;
    for (double v : r0) cost += v * v;
    std::vector<Vec> ck{t};
    double lambda = 1e-3;
    int small = 0;
    Mat J(N, p);
    threads = std::max(1, threads);
    for (int it = 0; it < iters; ++it) {
        auto work = [&](int j0) {  // forward-difference Jacobian, columns split over threads
            Vec rj;
            for (int j = j0; j < p; j += threads) {
                Vec t2 = t;
                const double h = 1e-6 * std::max(1.0, std::abs(t[size_t(j)]));
                t2[size_t(j)] += h;
                const bool ok = ml_resid(m, q, ex, t2, d, 0, te, rj);
                for (int k = 0; k < N; ++k) J(k, j) = ok ? (rj[size_t(k)] - r0[size_t(k)]) / h : 0.0;
            }
        };
        std::vector<std::thread> pool;
        for (int c = 1; c < threads; ++c) pool.emplace_back(work, c);
        work(0);
        for (auto& th : pool) th.join();
        Mat G(p, p);
        Vec g(size_t(p), 0.0);
        for (int k = 0; k < N; ++k) {
            const double* row = &J.a[size_t(k) * size_t(p)];
            for (int a = 0; a < p; ++a) {
                if (row[a] == 0.0) continue;
                g[size_t(a)] += row[a] * r0[size_t(k)];
                for (int b = a; b < p; ++b) G(a, b) += row[a] * row[b];
            }
        }
        for (int a = 0; a < p; ++a) for (int b = 0; b < a; ++b) G(a, b) = G(b, a);
        bool accepted = false;
        while (lambda < 1e10) {
            Mat Hm = G;
            for (int a = 0; a < p; ++a) Hm(a, a) += lambda * (G(a, a) + 1e-9);
            Vec step(static_cast<size_t>(p));
            for (int a = 0; a < p; ++a) step[size_t(a)] = -g[size_t(a)];
            if (!chol_solve(Hm, step)) { lambda *= 4; continue; }
            Vec tn(static_cast<size_t>(p));
            for (int a = 0; a < p; ++a) tn[size_t(a)] = t[size_t(a)] + step[size_t(a)];
            SModel mt = m;
            Noise qt = q;
            ml_unpack(mt, qt, ex, tn);
            Vec rn;
            if (rho_ok(mt.A) && (nn == 0 || certify_rho(qt.An, 0.999)) && ml_resid(m, q, ex, tn, d, 0, te, rn)) {
                double c2 = 0;
                for (double v : rn) c2 += v * v;
                if (std::isfinite(c2) && c2 < cost) {
                    const double rel = (cost - c2) / cost;
                    t = tn; r0 = rn; cost = c2; lambda = std::max(lambda / 3.0, 1e-12);
                    accepted = true;
                    ck.push_back(t);
                    small = rel < 1e-6 ? small + 1 : 0;
                    break;
                }
            }
            lambda *= 4;
        }
        res.iterations = it + 1;
        if (!accepted) { res.status = "lambda_max"; break; }
        if (small >= 3) { res.status = "converged"; break; }
    }
    // checkpoint with the lowest validation NLL among admissible ones
    double bv = std::numeric_limits<double>::infinity();
    res.checkpoints = int(ck.size());
    for (int i = 0; i < int(ck.size()); ++i) {
        SModel mc = m;
        Noise qc = q;
        ml_unpack(mc, qc, ex, ck[size_t(i)]);
        if (g_rho_sel > 0.0 && !certify_rho(mc.A, g_rho_sel)) continue;
        double v = ml_nll(mc, qc, d, te, ve);
        if (g_ml_select_sim) { const Scores2 sc = sscore(mc, d, te, ve, 1.0); v = sc.ok ? sc.va : std::numeric_limits<double>::infinity(); }
        if (g_ml_select_fn) { v = g_ml_select_fn(mc); if (!std::isfinite(v)) v = std::numeric_limits<double>::infinity(); res.sel_trace.push_back(v); }
        if (v < bv) { bv = v; res.checkpoint = i; }
    }
    if (res.checkpoint >= 0) {
        SModel mc = m;
        Noise qc = q;
        ml_unpack(mc, qc, ex, ck[size_t(res.checkpoint)]);
        m = mc;
        res.noise = qc;
        res.nll_val = (g_ml_select_fn || g_ml_select_sim) ? ml_nll(m, qc, d, te, ve) : bv;  // always the validation NLL
        res.nll_train = ml_nll(m, qc, d, 0, te);
    }
    return res;
}

}  // namespace ss
