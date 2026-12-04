#pragma once
// ss_sym.hpp — E-SS gate 2 (experiments/ess/ESS2_PREREG.md): state-space model with
// a SYMBOLIC nonlinear map g, evolved by a genetic search, plus the dense polynomial
// baseline expressed in the same representation. ss_core.hpp (gates 0/1) is unchanged.
//
// Model (inputs v = [u, 1]; signals s = [z_1..z_nz, u]):
//   z = Cz x + Dz v
//   w_i = N_i(s) / (1 + D_i(s)),  N_i = sum_num theta_t phi_t(s),  D_i = sum_den theta_t phi_t(s)
//   x+ = A x + B v + E w ;  y = C x + D v + F w
// A term phi_t is a product of factors; a factor is hp(s_j, p) or hp(tanh(s_j), p), where
// hp is the hybrid power (integer p: x^p; non-integer p: x*(x^2+eps^2)^((p-1)/2), the odd
// extension sign(x)|x|^p smoothed at 0 so that derivatives stay finite).
// Fitting: Levenberg–Marquardt on the training free-run error with exact sensitivities;
// accepted iterates are checkpointed and the final model is the checkpoint with the
// lowest RMSE on the first half of validation (V_A) among the non-diverging ones (the
// P6 rule of sim_refiner). |1 + D_i| < kMinDen counts as divergence.
#include "ss_core.hpp"

#include <map>
#include <set>
#include <sstream>

namespace ss {

constexpr double kSmooth = 1e-3;
constexpr double kMinDen = 0.1;
constexpr int kPrimPow = 0, kPrimTanh = 1;

struct Factor { int sig = 0; double p = 2.0; int prim = kPrimPow; };
struct Term { std::vector<Factor> f; bool den = false; };
struct Chan { std::vector<Term> t; };

inline bool int_exp(double p, int* n) {
    const double r = std::round(p);
    if (std::abs(p - r) > 1e-9 || r < 0 || r > 32) return false;
    *n = int(r);
    return true;
}

/** Hybrid power value and derivative. */
inline void hp(double x, double p, double& v, double& d) {
    int n;
    if (int_exp(p, &n)) {
        if (n == 0) { v = 1; d = 0; return; }
        double xm = 1;
        for (int i = 0; i < n - 1; ++i) xm *= x;
        v = xm * x; d = n * xm;
        return;
    }
    const double r2 = x * x + kSmooth * kSmooth, r = std::sqrt(r2);
    const double rp = std::pow(r, p - 1.0);
    v = x * rp;
    d = rp * (r2 + (p - 1.0) * x * x) / r2;
}

inline void factor_eval(const Factor& f, const double* s, double& v, double& d) {
    const double x = s[f.sig];
    if (f.prim == kPrimTanh) {
        const double t = std::tanh(x);
        double dv;
        hp(t, f.p, v, dv);
        d = dv * (1.0 - t * t);
    } else {
        hp(x, f.p, v, d);
    }
}

/** Term value and gradient w.r.t. the ns signals (grad must have size ns, zeroed here). */
inline double term_eval(const Term& t, const double* s, int ns, double* grad) {
    const int nf = int(t.f.size());
    double vals[8], ders[8];
    for (int a = 0; a < nf; ++a) factor_eval(t.f[a], s, vals[a], ders[a]);
    double prod = 1.0;
    for (int a = 0; a < nf; ++a) prod *= vals[a];
    if (grad) {
        for (int j = 0; j < ns; ++j) grad[j] = 0.0;
        for (int a = 0; a < nf; ++a) {
            double others = 1.0;
            for (int b = 0; b < nf; ++b) if (b != a) others *= vals[b];
            grad[t.f[a].sig] += others * ders[a];
        }
    }
    return prod;
}

inline std::string factor_str(const Factor& f, int nz) {
    std::ostringstream o;
    const std::string sig = f.sig < nz ? "z" + std::to_string(f.sig + 1) : "u";
    const std::string base = f.prim == kPrimTanh ? "tanh(" + sig + ")" : sig;
    int n;
    if (int_exp(f.p, &n) && n == 1) o << base;
    else o << base << "^" << f.p;
    return o.str();
}

inline std::string term_key(const Term& t, int nz) {
    std::vector<std::string> fs;
    for (const auto& f : t.f) fs.push_back(factor_str(f, nz));
    std::sort(fs.begin(), fs.end());
    std::string k = t.den ? "D:" : "N:";
    for (size_t i = 0; i < fs.size(); ++i) k += (i ? "*" : "") + fs[i];
    return k;
}

inline std::string chan_key(const Chan& c, int nz) {
    std::vector<std::string> ts;
    for (const auto& t : c.t) ts.push_back(term_key(t, nz));
    std::sort(ts.begin(), ts.end());
    std::string k;
    for (size_t i = 0; i < ts.size(); ++i) k += (i ? " + " : "") + ts[i];
    return k;
}

struct SModel {
    int nx = 0, nz = 0;
    Mat A, B, C, D, E, F, Cz, Dz;
    Vec x0, theta;
    std::vector<Chan> g;  // nz channels
    int ns() const { return nz + 1; }
    int nterms() const { int n = 0; for (const auto& c : g) n += int(c.t.size()); return n; }
    int nparams() const {
        return nx * nx + nx * kNu + nx + kNu + nx + nx * nz + nz + nz * nx + nz * kNu + nterms();
    }
    template <class Fn> void for_each(Fn f) {
        for (double& v : A.a) f(v);
        for (double& v : B.a) f(v);
        for (double& v : C.a) f(v);
        for (double& v : D.a) f(v);
        for (double& v : x0) f(v);
        for (double& v : E.a) f(v);
        for (double& v : F.a) f(v);
        for (double& v : Cz.a) f(v);
        for (double& v : Dz.a) f(v);
        for (double& v : theta) f(v);
    }
    Vec pack() const { Vec t; const_cast<SModel*>(this)->for_each([&](double& v) { t.push_back(v); }); return t; }
    void unpack(const Vec& t) { size_t i = 0; for_each([&](double& v) { v = t[i++]; }); }
    int oA() const { return 0; }
    int oB() const { return nx * nx; }
    int oC() const { return oB() + nx * kNu; }
    int oD() const { return oC() + nx; }
    int oX0() const { return oD() + kNu; }
    int oE() const { return oX0() + nx; }
    int oF() const { return oE() + nx * nz; }
    int oCz() const { return oF() + nz; }
    int oDz() const { return oCz() + nz * nx; }
    int oTh() const { return oDz() + nz * kNu; }
    int oThC(int i) const { int o = oTh(); for (int c = 0; c < i; ++c) o += int(g[c].t.size()); return o; }

    std::string equation() const {
        std::ostringstream o;
        o.precision(6);
        int idx = 0;
        for (int i = 0; i < nz; ++i) {
            std::ostringstream num, den;
            bool hn = false, hd = false;
            for (const auto& t : g[i].t) {
                std::vector<std::string> fs;
                for (const auto& f : t.f) fs.push_back(factor_str(f, nz));
                std::string ts;
                for (size_t a = 0; a < fs.size(); ++a) ts += (a ? "*" : "") + fs[a];
                auto& os = t.den ? den : num;
                bool& h = t.den ? hd : hn;
                os << (h ? " + " : "") << theta[idx++] << "*" << ts;
                h = true;
            }
            o << (i ? "; " : "") << "w" << i + 1 << " = " << (hn ? "(" + num.str() + ")" : "0");
            if (hd) o << " / (1 + " << den.str() << ")";
        }
        return o.str();
    }
};

/** Dense separable polynomial g (the gate-1 NL-LFR): channel i = sum_{d=2..deg} theta z_i^d. */
inline void set_dense(SModel& m, int deg) {
    m.g.assign(m.nz, Chan{});
    for (int i = 0; i < m.nz; ++i)
        for (int d = 2; d <= deg; ++d) m.g[i].t.push_back(Term{{Factor{i, double(d), kPrimPow}}, false});
    m.theta.assign(m.nterms(), 0.0);
}

/** Same initialisation as ss::add_nonlinear (identical random draws), dense g of degree deg. */
inline SModel dense_from_linear(const Model& lin, const Data& d, int train_end, int nz, int deg, std::uint64_t seed) {
    const Model nl = add_nonlinear(lin, d, train_end, nz, deg, seed);
    SModel m;
    m.nx = nl.nx; m.nz = nz;
    m.A = nl.A; m.B = nl.B; m.C = nl.C; m.D = nl.D; m.E = nl.E; m.F = nl.F; m.Cz = nl.Cz; m.Dz = nl.Dz;
    m.x0 = nl.x0;
    set_dense(m, deg);
    return m;
}

/** Simulation with optional sensitivities (as ss::simulate) and optional trace of
 *  signals s (n x ns) and latent w (n x nz) over [0, n_sim). */
inline bool ssimulate(const SModel& m, const Data& d, int n_sim, Vec* yhat, int k_from, int k_to, Accum* acc,
                      Mat* jac = nullptr, Mat* trace_s = nullptr, Mat* trace_w = nullptr) {
    const int nx = m.nx, nz = m.nz, ns = m.ns();
    const bool sens = acc != nullptr || jac != nullptr;
    const int p = sens ? m.nparams() : 0;
    Vec x = m.x0, xn(nx), s(ns), w(nz), v(kNu);
    Mat S, Sn, dz, dw, dwds(nz, ns);
    Vec dy, grad(ns);
    std::vector<Vec> phi(nz);
    if (sens) {
        S = Mat(nx, p); Sn = Mat(nx, p); dz = Mat(nz, p); dw = Mat(nz, p); dy.assign(p, 0.0);
        for (int i = 0; i < nx; ++i) S(i, m.oX0() + i) = 1.0;
        if (acc) { acc->G = Mat(p, p); acc->g.assign(p, 0.0); acc->sse = 0; acc->count = 0; }
        if (jac) *jac = Mat(std::max(0, k_to - k_from), p);
    }
    if (trace_s) *trace_s = Mat(n_sim, ns);
    if (trace_w) *trace_w = Mat(n_sim, nz);
    if (yhat) yhat->assign(n_sim, 0.0);
    std::vector<Vec> dphids;  // per term gradients (reused)
    for (int k = 0; k < n_sim; ++k) {
        v[0] = d.u[k]; v[1] = 1.0;
        for (int i = 0; i < nz; ++i) {
            double a = 0;
            for (int j = 0; j < nx; ++j) a += m.Cz(i, j) * x[j];
            for (int q = 0; q < kNu; ++q) a += m.Dz(i, q) * v[q];
            s[i] = a;
        }
        s[nz] = d.u[k];
        // w and dw/ds, dw/dtheta (direct)
        int th = 0;
        for (int i = 0; i < nz; ++i) {
            const auto& tt = m.g[i].t;
            const int nt = int(tt.size());
            phi[i].assign(nt, 0.0);
            dphids.assign(nt, Vec(ns, 0.0));
            double N = 0, Dn = 1.0;
            for (int t = 0; t < nt; ++t) {
                phi[i][t] = term_eval(tt[t], s.data(), ns, sens ? dphids[t].data() : nullptr);
                (tt[t].den ? Dn : N) += m.theta[th + t] * phi[i][t];
            }
            if (!std::isfinite(N) || !std::isfinite(Dn) || std::abs(Dn) < kMinDen) return false;
            w[i] = N / Dn;
            if (sens) {
                for (int j = 0; j < ns; ++j) {
                    double dN = 0, dD = 0;
                    for (int t = 0; t < nt; ++t) (tt[t].den ? dD : dN) += m.theta[th + t] * dphids[t][j];
                    dwds(i, j) = (dN - w[i] * dD) / Dn;
                }
                // store direct theta derivatives temporarily in phi (scaled)
                for (int t = 0; t < nt; ++t) phi[i][t] = (tt[t].den ? -w[i] * phi[i][t] : phi[i][t]) / Dn;
            }
            th += nt;
        }
        if (trace_s) for (int j = 0; j < ns; ++j) (*trace_s)(k, j) = s[j];
        if (trace_w) for (int i = 0; i < nz; ++i) (*trace_w)(k, i) = w[i];
        double yk = 0;
        for (int j = 0; j < nx; ++j) yk += m.C(0, j) * x[j];
        for (int q = 0; q < kNu; ++q) yk += m.D(0, q) * v[q];
        for (int i = 0; i < nz; ++i) yk += m.F(0, i) * w[i];
        if (!std::isfinite(yk)) return false;
        if (yhat) (*yhat)[k] = yk;
        const bool score = k >= k_from && k < k_to;
        if (sens) {
            for (int i = 0; i < nz; ++i) {
                for (int c = 0; c < p; ++c) {
                    double a = 0;
                    for (int j = 0; j < nx; ++j) a += m.Cz(i, j) * S(j, c);
                    dz(i, c) = a;
                }
                for (int j = 0; j < nx; ++j) dz(i, m.oCz() + i * nx + j) += x[j];
                for (int q = 0; q < kNu; ++q) dz(i, m.oDz() + i * kNu + q) += v[q];
            }
            int o = m.oTh();
            for (int i = 0; i < nz; ++i) {
                for (int c = 0; c < p; ++c) {
                    double a = 0;
                    for (int j = 0; j < nz; ++j) a += dwds(i, j) * dz(j, c);  // u (j = nz) does not depend on theta
                    dw(i, c) = a;
                }
                for (int t = 0; t < int(m.g[i].t.size()); ++t) dw(i, o + t) += phi[i][t];
                o += int(m.g[i].t.size());
            }
            if (score) {
                for (int c = 0; c < p; ++c) {
                    double a = 0;
                    for (int j = 0; j < nx; ++j) a += m.C(0, j) * S(j, c);
                    for (int i = 0; i < nz; ++i) a += m.F(0, i) * dw(i, c);
                    dy[c] = a;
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
            for (int i = 0; i < nx; ++i) {
                for (int c = 0; c < p; ++c) {
                    double a = 0;
                    for (int j = 0; j < nx; ++j) a += m.A(i, j) * S(j, c);
                    for (int l = 0; l < nz; ++l) a += m.E(i, l) * dw(l, c);
                    Sn(i, c) = a;
                }
                for (int j = 0; j < nx; ++j) Sn(i, m.oA() + i * nx + j) += x[j];
                for (int q = 0; q < kNu; ++q) Sn(i, m.oB() + i * kNu + q) += v[q];
                for (int l = 0; l < nz; ++l) Sn(i, m.oE() + i * nz + l) += w[l];
            }
            std::swap(S, Sn);
        }
        for (int i = 0; i < nx; ++i) {
            double a = 0;
            for (int j = 0; j < nx; ++j) a += m.A(i, j) * x[j];
            for (int q = 0; q < kNu; ++q) a += m.B(i, q) * v[q];
            for (int l = 0; l < nz; ++l) a += m.E(i, l) * w[l];
            if (!std::isfinite(a) || std::abs(a) > kStateBound) return false;
            xn[i] = a;
        }
        std::swap(x, xn);
    }
    if (acc)
        for (int a = 0; a < p; ++a)
            for (int b = 0; b < a; ++b) acc->G(a, b) = acc->G(b, a);
    return true;
}

inline double smse(const SModel& m, const Data& d, int k_from, int k_to) {
    Vec yh;
    if (!ssimulate(m, d, k_to, &yh, k_from, k_to, nullptr)) return std::numeric_limits<double>::infinity();
    double s = 0;
    for (int k = k_from; k < k_to; ++k) { const double r = yh[k] - d.y[k]; s += r * r; }
    return s / std::max(1, k_to - k_from);
}

/** LM on the training free-run MSE (rows [k_from, k_to)); every `every`-th accepted
 *  iterate (and iterate 0 and the last one) is appended to ckpts. */
inline LmResult slm_fit(SModel& m, const Data& d, int k_from, int k_to, int max_iter, std::vector<Vec>* ckpts,
                        int every = 5) {
    LmResult res;
    double cost = smse(m, d, k_from, k_to);
    res.mse0 = cost;
    if (ckpts) ckpts->push_back(m.pack());
    if (!std::isfinite(cost)) { res.mse = cost; res.status = "diverged_at_start"; return res; }
    double lambda = 1e-3;
    int small = 0;
    res.status = "max_iter";
    for (int it = 0; it < max_iter; ++it) {
        res.iterations = it + 1;
        Accum acc;
        if (!ssimulate(m, d, k_to, nullptr, k_from, k_to, &acc)) { res.status = "diverged"; break; }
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
            const double c2 = smse(m, d, k_from, k_to);
            if (std::isfinite(c2) && c2 < cost && rho_ok(m.A)) {
                const double rel = (cost - c2) / cost;
                cost = c2;
                lambda = std::max(lambda / 3.0, 1e-12);
                accepted = true;
                res.accepted++;
                if (ckpts && res.accepted % every == 0) ckpts->push_back(m.pack());
                small = rel < 1e-9 ? small + 1 : 0;
                break;
            }
            m.unpack(theta);
            lambda *= 4;
        }
        if (!accepted) { res.status = "lambda_max"; break; }
        if (small >= 5) { res.status = "converged"; break; }
    }
    if (ckpts) ckpts->push_back(m.pack());
    res.mse = cost;
    return res;
}

struct Scores2 { double train = NAN, val = NAN, va = NAN, vb = NAN; bool ok = false; };

/** A8 --score-bounded: when set, sscore uses this function instead (validation simulation with g
 *  bounded outside the training range, as in the hold-out evaluation). nullptr (default) = unchanged. */
inline Scores2 (*g_score_hook)(const SModel&, const Data&, int, int, double) = nullptr;

/** Scores in original units (sy = output std); all NaN when the simulation diverges. */
inline Scores2 sscore(const SModel& m, const Data& d, int te, int ve, double sy) {
    if (g_score_hook) return g_score_hook(m, d, te, ve, sy);
    Scores2 s;
    Vec yh;
    if (!ssimulate(m, d, ve, &yh, 0, 0, nullptr)) return s;
    auto rmse = [&](int a, int b) {
        double q = 0;
        for (int k = a; k < b; ++k) { const double r = yh[k] - d.y[k]; q += r * r; }
        return std::sqrt(q / std::max(1, b - a)) * sy;
    };
    const int mid = te + (ve - te) / 2;
    s.train = rmse(0, te); s.val = rmse(te, ve); s.va = rmse(te, mid); s.vb = rmse(mid, ve);
    s.ok = std::isfinite(s.val) && std::isfinite(s.train);
    if (!s.ok) s = Scores2{};
    return s;
}

/** Picks the checkpoint with the lowest V_A among non-diverging ones; returns index or -1. */
inline int pick_checkpoint(SModel& m, const std::vector<Vec>& ck, const Data& d, int te, int ve, double sy,
                           Scores2* best_scores) {
    int best = -1;
    double bva = std::numeric_limits<double>::infinity();
    for (size_t i = 0; i < ck.size(); ++i) {
        m.unpack(ck[i]);
        const Scores2 s = sscore(m, d, te, ve, sy);
        if (s.ok && s.va < bva && (g_rho_sel <= 0.0 || certify_rho(m.A, g_rho_sel))) { bva = s.va; best = int(i); if (best_scores) *best_scores = s; }
    }
    if (best >= 0) m.unpack(ck[best]);
    return best;
}


// ── Structure search ──────────────────────────────────────────────────────────────
// Level 1 (cheap, initial population only): least squares of the terms of a channel on
// the latent (signals, w) traces of the dense model. Level 2 (selection): memetic search,
// every candidate structure gets a short LM on the training free-run error over a
// training subset; fitness = n*ln(mse/var(y)) + bic*k*ln(n), k = number of g terms.

struct GaCfg {
    int pop = 16, gens = 12, max_terms = 4, max_factors = 2, elite = 2, tour = 3, short_iters = 15;
    double p_den = 0.2, p_tanh = 0.25, bic = 1.0, p_cross = 0.5;
    std::vector<double> exps{0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 4.0, 5.0};
};

/** Removes duplicate terms (same canonical key) within a channel. */
inline void dedupe(Chan& c, int nz) {
    std::set<std::string> seen;
    std::vector<Term> out;
    for (const auto& t : c.t)
        if (seen.insert(term_key(t, nz)).second) out.push_back(t);
    c.t = out;
}

struct ChanFit { Chan c; Vec theta; double mse = std::numeric_limits<double>::infinity(); };

/** Least squares of w on the terms of a channel with the pseudo-linear rational trick
 *  (w (1 + D) = N  =>  w = N - w D) over rows [0, n); mse of N/(1+D); +inf if |1+D| < kMinDen. */
inline ChanFit fit_chan(const Chan& c, const Mat& S, const Vec& w, int ns, int n) {
    ChanFit r;
    r.c = c;
    const int nt = int(c.t.size());
    if (nt == 0) return r;
    Mat X(n, nt), phi(n, nt);
    Vec wn(w.begin(), w.begin() + n);
    for (int k = 0; k < n; ++k) {
        const double* s = &S.a[size_t(k) * ns];
        for (int t = 0; t < nt; ++t) {
            const double v = term_eval(c.t[t], s, ns, nullptr);
            phi(k, t) = v;
            X(k, t) = c.t[t].den ? -w[k] * v : v;
        }
    }
    for (double v : X.a) if (!std::isfinite(v)) return r;
    r.theta = lstsq(X, wn, 1e-10);
    double q = 0;
    for (int k = 0; k < n; ++k) {
        double N = 0, Dn = 1.0;
        for (int t = 0; t < nt; ++t) (c.t[t].den ? Dn : N) += r.theta[t] * phi(k, t);
        if (std::abs(Dn) < kMinDen || !std::isfinite(N)) { r.theta.assign(nt, 0.0); return r; }
        const double e = N / Dn - w[k];
        q += e * e;
    }
    r.mse = q / n;
    return r;
}

struct GaOps {
    const GaCfg& cfg;
    int ns;
    std::mt19937_64 rng;
    std::uniform_real_distribution<double> U{0.0, 1.0};
    GaOps(const GaCfg& c, int ns_, std::uint64_t seed) : cfg(c), ns(ns_), rng(seed) {}
    int ri(int a, int b) { return a + int(U(rng) * (b - a + 1)) % (b - a + 1); }
    Factor rand_factor() {
        Factor f;
        f.sig = ri(0, ns - 1);
        f.p = cfg.exps[ri(0, int(cfg.exps.size()) - 1)];
        f.prim = U(rng) < cfg.p_tanh ? kPrimTanh : kPrimPow;
        return f;
    }
    Term rand_term() {
        Term t;
        const int nf = ri(1, cfg.max_factors);
        for (int a = 0; a < nf; ++a) t.f.push_back(rand_factor());
        t.den = U(rng) < cfg.p_den;
        return t;
    }
    Chan rand_chan() {
        Chan c;
        const int nt = ri(1, cfg.max_terms);
        for (int a = 0; a < nt; ++a) c.t.push_back(rand_term());
        return c;
    }
    Chan mutate(Chan c) {
        const int op = ri(0, 6);
        if (c.t.empty() || op == 0) { if (int(c.t.size()) < cfg.max_terms) c.t.push_back(rand_term()); return c; }
        Term& t = c.t[ri(0, int(c.t.size()) - 1)];
        switch (op) {
            case 1: if (c.t.size() > 1) c.t.erase(c.t.begin() + ri(0, int(c.t.size()) - 1)); break;
            case 2: t.f[ri(0, int(t.f.size()) - 1)].p = cfg.exps[ri(0, int(cfg.exps.size()) - 1)]; break;
            case 3: t.f[ri(0, int(t.f.size()) - 1)].sig = ri(0, ns - 1); break;
            case 4: { Factor& f = t.f[ri(0, int(t.f.size()) - 1)]; f.prim = f.prim == kPrimPow ? kPrimTanh : kPrimPow; } break;
            case 5: if (int(t.f.size()) < cfg.max_factors) t.f.push_back(rand_factor()); else if (t.f.size() > 1) t.f.pop_back(); break;
            case 6: t.den = !t.den; break;
        }
        return c;
    }
    Chan crossover(const Chan& a, const Chan& b) {
        Chan c;
        for (const auto& t : a.t) if (U(rng) < 0.5) c.t.push_back(t);
        for (const auto& t : b.t) if (U(rng) < 0.5 && int(c.t.size()) < cfg.max_terms) c.t.push_back(t);
        if (c.t.empty()) c.t.push_back(a.t.empty() ? rand_term() : a.t[0]);
        return c;
    }
};

/** Level-1 search on latent data (tests and initial population). */
inline std::vector<ChanFit> ga_channel(const Mat& S, const Vec& w, int nz, std::uint64_t seed, const GaCfg& cfg, int top_k,
                                       const Chan* seed_chan = nullptr, int gens = 40, int pop_n = 40) {
    const int ns = nz + 1, n = std::min(S.r, int(w.size()));  // w may cover only the first rows of S
    GaOps ops(cfg, ns, seed);
    double var = 0, mu = 0;
    for (int k = 0; k < n; ++k) mu += w[k];
    mu /= n;
    for (int k = 0; k < n; ++k) var += (w[k] - mu) * (w[k] - mu);
    var = std::max(var / n, 1e-300);
    struct Ind { ChanFit f; double fit; };
    std::map<std::string, Ind> cache;
    auto evaluate = [&](Chan c) -> Ind {
        dedupe(c, nz);
        const std::string key = chan_key(c, nz);
        auto it = cache.find(key);
        if (it != cache.end()) return it->second;
        ChanFit f = fit_chan(c, S, w, ns, n);
        const double fit = std::isfinite(f.mse)
            ? n * std::log(f.mse / var + 1e-12) + cfg.bic * double(c.t.size()) * std::log(double(n))
            : std::numeric_limits<double>::infinity();
        return cache[key] = Ind{f, fit};
    };
    std::vector<Ind> pop;
    if (seed_chan) pop.push_back(evaluate(*seed_chan));
    while (int(pop.size()) < pop_n) pop.push_back(evaluate(ops.rand_chan()));
    auto better = [](const Ind& a, const Ind& b) { return a.fit < b.fit; };
    for (int gen = 0; gen < gens; ++gen) {
        std::sort(pop.begin(), pop.end(), better);
        std::vector<Ind> next(pop.begin(), pop.begin() + std::min<size_t>(size_t(cfg.elite), pop.size()));
        auto pick = [&]() {
            int best = ops.ri(0, int(pop.size()) - 1);
            for (int a = 1; a < cfg.tour; ++a) { const int c = ops.ri(0, int(pop.size()) - 1); if (pop[c].fit < pop[best].fit) best = c; }
            return pop[best].f.c;
        };
        while (int(next.size()) < pop_n) {
            Chan c = ops.U(ops.rng) < cfg.p_cross ? ops.crossover(pick(), pick()) : pick();
            next.push_back(evaluate(ops.mutate(c)));
        }
        pop = next;
    }
    std::vector<Ind> all;
    for (auto& kv : cache) all.push_back(kv.second);
    std::sort(all.begin(), all.end(), better);
    std::vector<ChanFit> top;
    for (auto& f : all) {
        if (!std::isfinite(f.fit)) break;
        top.push_back(f.f);
        if (int(top.size()) >= top_k) break;
    }
    return top;
}

struct Cand {
    std::vector<Chan> g;
    Vec theta;
    double mse = std::numeric_limits<double>::infinity(), fit = std::numeric_limits<double>::infinity();
    std::string key;
};

inline std::string cand_key(const std::vector<Chan>& g, int nz) {
    std::string k;
    for (size_t i = 0; i < g.size(); ++i) k += (i ? " | " : "") + chan_key(g[i], nz);
    return k;
}

/**
 * Level-2 memetic search. base: the dense model; its linear part, Cz, Dz, E and F are the
 * start of every candidate. S, W: latent traces of base over training rows (start values
 * of theta by fit_chan). n_sub: training rows used by the short LM. Returns the top_k
 * distinct candidates by fitness (structure and theta after the short LM).
 */
inline std::vector<Cand> memetic_search(const SModel& base, const Data& d, const Mat& S, const Mat& W, int n_sub,
                                        std::uint64_t seed, const GaCfg& cfg, int top_k, int* evals = nullptr) {
    const int nz = base.nz, ns = nz + 1;
    GaOps ops(cfg, ns, seed);
    double vy = 0, my = 0;
    for (int k = 0; k < n_sub; ++k) my += d.y[k];
    my /= n_sub;
    for (int k = 0; k < n_sub; ++k) vy += (d.y[k] - my) * (d.y[k] - my);
    vy = std::max(vy / n_sub, 1e-300);
    std::vector<Vec> wcol(nz, Vec(n_sub));
    for (int i = 0; i < nz; ++i) for (int k = 0; k < n_sub; ++k) wcol[i][k] = W(k, i);
    std::map<std::string, Cand> cache;
    auto evaluate = [&](std::vector<Chan> g) -> Cand {
        for (auto& c : g) dedupe(c, nz);
        const std::string key = cand_key(g, nz);
        auto it = cache.find(key);
        if (it != cache.end()) return it->second;
        SModel m = base;
        m.g = g;
        m.theta.clear();
        int k_terms = 0;
        for (int i = 0; i < nz; ++i) {
            const ChanFit f = fit_chan(g[i], S, wcol[i], ns, n_sub);
            Vec th = f.theta;
            th.resize(g[i].t.size(), 0.0);
            m.theta.insert(m.theta.end(), th.begin(), th.end());
            k_terms += int(g[i].t.size());
        }
        slm_fit(m, d, 0, n_sub, cfg.short_iters, nullptr);
        Cand c;
        c.g = g; c.key = key; c.theta = m.theta;
        c.mse = smse(m, d, 0, n_sub);
        c.fit = std::isfinite(c.mse) ? n_sub * std::log(c.mse / vy + 1e-12) + cfg.bic * k_terms * std::log(double(n_sub))
                                     : std::numeric_limits<double>::infinity();
        if (evals) ++*evals;
        return cache[key] = c;
    };
    std::vector<Cand> pop;
    pop.push_back(evaluate(base.g));  // the dense structure itself
    std::vector<std::vector<ChanFit>> lat(nz);
    for (int i = 0; i < nz; ++i) lat[i] = ga_channel(S, wcol[i], nz, seed * 7919ull + std::uint64_t(i), cfg, 3, &base.g[i], 20, 24);
    for (int r = 0; r < 3; ++r) {
        std::vector<Chan> g(nz);
        for (int i = 0; i < nz; ++i) g[i] = lat[i].empty() ? base.g[i] : lat[i][std::min<size_t>(size_t(r), lat[i].size() - 1)].c;
        pop.push_back(evaluate(g));
    }
    while (int(pop.size()) < cfg.pop) {
        std::vector<Chan> g(nz);
        for (auto& c : g) c = ops.rand_chan();
        pop.push_back(evaluate(g));
    }
    auto better = [](const Cand& a, const Cand& b) { return a.fit < b.fit; };
    for (int gen = 0; gen < cfg.gens; ++gen) {
        std::sort(pop.begin(), pop.end(), better);
        std::vector<Cand> next(pop.begin(), pop.begin() + cfg.elite);
        auto pick = [&]() {
            int best = ops.ri(0, int(pop.size()) - 1);
            for (int a = 1; a < cfg.tour; ++a) { const int c = ops.ri(0, int(pop.size()) - 1); if (pop[c].fit < pop[best].fit) best = c; }
            return pop[best].g;
        };
        while (int(next.size()) < cfg.pop) {
            std::vector<Chan> g = pick();
            const int i = ops.ri(0, nz - 1);
            if (ops.U(ops.rng) < cfg.p_cross) g[i] = ops.crossover(g[i], pick()[i]);
            g[i] = ops.mutate(g[i]);
            next.push_back(evaluate(g));
        }
        pop = next;
    }
    std::vector<Cand> all;
    for (auto& kv : cache) all.push_back(kv.second);
    std::sort(all.begin(), all.end(), better);
    std::vector<Cand> top;
    for (auto& c : all) {
        if (!std::isfinite(c.fit)) break;
        top.push_back(c);
        if (int(top.size()) >= top_k) break;
    }
    return top;
}

}  // namespace ss
