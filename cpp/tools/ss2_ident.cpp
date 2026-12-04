// aegis_ss2 — E-SS gate 2 (experiments/ess/ESS2_PREREG.md). Estimation CSV only.
// Per seed, two paired arms on the same linear backbone:
//   DENSE: gate-1 NL-LFR (separable polynomial, degree deg), LM on training free-run
//          error, final model = checkpoint with lowest V_A among non-diverging ones.
//   SYMB:  latent traces (z, u; w) of the DENSE model on the training rows -> genetic
//          search of a symbolic g per channel (least squares, rational trick, BIC) ->
//          top-K candidates -> joint LM refinement (same checkpoint rule) -> the
//          candidate/checkpoint with the lowest V_A.
// On divergence every score is null (gate-1 defect fixed).
//
//   aegis_ss2 --data est.csv --train-end N --val-end M --nx n --nz z --deg d --seed s
//             [--n-arx 30 --hank 40 --iters-lin 300 --iters-nl 1000 --iters-ref 300
//              --top 3 --ga-pop 40 --ga-gens 40] --out r.json
#include "ss_ekf.hpp"  // includes ss_sym.hpp (A9 noise model)

#include <algorithm>
#include <array>
#include <chrono>
#include <cstdlib>
#include <fstream>
#include <iomanip>
#include <iostream>

namespace {

bool read_csv(const std::string& path, ss::Vec& u, ss::Vec& y) {
    std::ifstream f(path);
    if (!f) return false;
    std::string line;
    std::getline(f, line);
    while (std::getline(f, line)) {
        if (line.empty()) continue;
        const auto c = line.find(',');
        if (c == std::string::npos) return false;
        u.push_back(std::strtod(line.c_str(), nullptr));
        y.push_back(std::strtod(line.c_str() + c + 1, nullptr));
    }
    return !u.empty();
}

std::string jnum(double v) {
    if (!std::isfinite(v)) return "null";
    std::ostringstream o;
    o << std::setprecision(10) << v;
    return o.str();
}

std::string jstr(const std::string& s) {
    std::string o = "\"";
    for (char c : s) { if (c == '"' || c == '\\') o += '\\'; o += c; }
    return o + "\"";
}

std::string jscores(const ss::Scores2& s) {
    return "\"train\":" + jnum(s.train) + ",\"val\":" + jnum(s.val) + ",\"va\":" + jnum(s.va) + ",\"vb\":" + jnum(s.vb);
}

double secs(std::chrono::steady_clock::time_point t) {
    return std::chrono::duration<double>(std::chrono::steady_clock::now() - t).count();
}

// ── A4 (experiments/a4/A4_PREREG.md): evaluation on a sealed hold-out segment ─────────
// The model is fixed. Only the initial state x0 is estimated, by Levenberg–Marquardt on
// the free-run error over the first `warm` hold-out samples (exact sensitivities, x0
// columns), starting from x0 = 0. RMSE in original units over [from, N).
struct HoldoutScore {
    double rmse = NAN, rmse_late = NAN, warm_rmse = NAN;
    double rmse_clip = NAN, rmse_late_clip = NAN;  // with the latent z clamped to its training range
    int iters = 0, div_row = -1, div_row_clip = -1;
    std::vector<std::array<double, 4>> sweep;  // margin, rmse, rmseLate, divRow (clamp margin sweep, descriptive)
    std::vector<std::array<double, 4>> sweep_lin;  // A7: same sweep with linear extension instead of the clamp
    std::vector<std::array<double, 4>> sweep_cap;  // A7: linear extension at the registered margin, per cap
    double rmse_lin = NAN, rmse_late_lin = NAN;    // A7: linear extension at the registered margin
    int div_row_lin = -1;
    double ztrain_lo = NAN, ztrain_hi = NAN, zhold_lo = NAN, zhold_hi = NAN;  // channel-wise min/max over all z
    bool ok = false;
};

/** Plain simulation (same equations and divergence rules as ss::ssimulate) with an optional
 *  clamp of the latent signals z_i to [lo_i, hi_i]; returns the first divergent row or -1. */
int esim(const ss::SModel& m, const ss::Data& d, int n, bool clip, const ss::Vec& lo, const ss::Vec& hi, ss::Vec& yh,
         double* zlo, double* zhi, bool lin_ext = false, double cap = -1.0) {
    const int nx = m.nx, nz = m.nz, ns = m.ns();
    ss::Vec x = m.x0, xn(nx), s(ns), w(nz), v(ss::kNu), ds(ns, 0.0), gt(ns), gN(ns), gD(ns);
    yh.assign(n, 0.0);
    for (int k = 0; k < n; ++k) {
        v[0] = d.u[k]; v[1] = 1.0;
        for (int i = 0; i < nz; ++i) {
            double a = 0;
            for (int j = 0; j < nx; ++j) a += m.Cz(i, j) * x[j];
            for (int q = 0; q < ss::kNu; ++q) a += m.Dz(i, q) * v[q];
            if (zlo) { *zlo = std::min(*zlo, a); *zhi = std::max(*zhi, a); }
            s[i] = clip ? std::clamp(a, lo[i], hi[i]) : a;
            ds[i] = a - s[i];
        }
        s[nz] = (clip && int(lo.size()) > nz) ? std::clamp(d.u[k], lo[nz], hi[nz]) : d.u[k];  // A5 --u-clip
        ds[nz] = d.u[k] - s[nz];
        if (clip && lin_ext && cap >= 0.0)  // A7 --extrap lin with a cap: the tangent extension stops at cap x range
            for (int j = 0; j < ns && j < int(lo.size()); ++j) { const double wd = cap * (hi[j] - lo[j]); ds[j] = std::clamp(ds[j], -wd, wd); }
        int th = 0;
        for (int i = 0; i < nz; ++i) {
            double N = 0, Dn = 1.0;
            if (clip && lin_ext) {
                // A7 --extrap lin: outside [lo, hi], g continues along its tangent at the boundary,
                // w = g(s_c) + grad g(s_c) . (s - s_c), instead of staying constant (clamp).
                std::fill(gN.begin(), gN.end(), 0.0);
                std::fill(gD.begin(), gD.end(), 0.0);
                for (const auto& t : m.g[i].t) {
                    const double c = m.theta[th++], val = ss::term_eval(t, s.data(), ns, gt.data());
                    (t.den ? Dn : N) += c * val;
                    ss::Vec& gg = t.den ? gD : gN;
                    for (int j = 0; j < ns; ++j) gg[j] += c * gt[j];
                }
                if (!std::isfinite(N) || !std::isfinite(Dn) || std::abs(Dn) < ss::kMinDen) return k;
                double wl = N / Dn;
                for (int j = 0; j < ns; ++j) if (ds[j] != 0.0) wl += (gN[j] * Dn - N * gD[j]) / (Dn * Dn) * ds[j];
                if (!std::isfinite(wl)) return k;
                w[i] = wl;
                continue;
            }
            for (const auto& t : m.g[i].t) (t.den ? Dn : N) += m.theta[th++] * ss::term_eval(t, s.data(), ns, nullptr);
            if (!std::isfinite(N) || !std::isfinite(Dn) || std::abs(Dn) < ss::kMinDen) return k;
            w[i] = N / Dn;
        }
        double yk = 0;
        for (int j = 0; j < nx; ++j) yk += m.C(0, j) * x[j];
        for (int q = 0; q < ss::kNu; ++q) yk += m.D(0, q) * v[q];
        for (int i = 0; i < nz; ++i) yk += m.F(0, i) * w[i];
        if (!std::isfinite(yk)) return k;
        yh[k] = yk;
        for (int i = 0; i < nx; ++i) {
            double a = 0;
            for (int j = 0; j < nx; ++j) a += m.A(i, j) * x[j];
            for (int q = 0; q < ss::kNu; ++q) a += m.B(i, q) * v[q];
            for (int l = 0; l < nz; ++l) a += m.E(i, l) * w[l];
            if (!std::isfinite(a) || std::abs(a) > ss::kStateBound) return k;
            xn[i] = a;
        }
        std::swap(x, xn);
    }
    return -1;
}

double g_clip_margin = 0.0;  // --clip-margin
bool g_u_clip = false;        // A5 --u-clip: u inside g also clamped (training range, same margin)
bool g_extrap_lin = false;    // A7 --extrap lin: also report the linear extension of g beyond the range
double g_extrap_cap = -1.0;   // A7 --extrap-cap M: the extension stops M x range beyond the boundary (<0: none)

HoldoutScore holdout_score(ss::SModel m, const ss::Data& h, int warm, int late, double sy, const ss::Data& dtr, int te) {
    HoldoutScore r;
    const int nx = m.nx, n = int(h.u.size());
    // training range of each latent z_i (model with its trained x0, training rows)
    ss::Vec lo(m.nz, std::numeric_limits<double>::infinity()), hi(m.nz, -std::numeric_limits<double>::infinity());
    {
        ss::Mat St;
        if (!ss::ssimulate(m, dtr, te, nullptr, 0, 0, nullptr, nullptr, &St)) return r;
        for (int k = 0; k < te; ++k)
            for (int i = 0; i < m.nz; ++i) { lo[i] = std::min(lo[i], St(k, i)); hi[i] = std::max(hi[i], St(k, i)); }
        r.ztrain_lo = *std::min_element(lo.begin(), lo.end());
        r.ztrain_hi = *std::max_element(hi.begin(), hi.end());
        if (g_u_clip) {
            double ul = std::numeric_limits<double>::infinity(), uh = -ul;
            for (int k = 0; k < te; ++k) { ul = std::min(ul, dtr.u[k]); uh = std::max(uh, dtr.u[k]); }
            lo.push_back(ul); hi.push_back(uh);
        }
    }
    m.x0.assign(nx, 0.0);
    auto warm_mse = [&](const ss::SModel& mm) { return ss::smse(mm, h, 0, warm); };
    double cost = warm_mse(m), lambda = 1e-3;
    for (int it = 0; it < 50 && std::isfinite(cost); ++it) {
        ss::Mat J;
        ss::Vec yh;
        if (!ss::ssimulate(m, h, warm, &yh, 0, warm, nullptr, &J)) break;
        ss::Mat G(nx, nx);
        ss::Vec g(nx, 0.0);
        const int o = m.oX0();
        for (int k = 0; k < warm; ++k) {
            const double e = yh[k] - h.y[k];
            for (int a = 0; a < nx; ++a) {
                g[a] += J(k, o + a) * e;
                for (int b = 0; b < nx; ++b) G(a, b) += J(k, o + a) * J(k, o + b);
            }
        }
        bool accepted = false;
        const ss::Vec x0 = m.x0;
        while (lambda < 1e12) {
            ss::Mat H = G;
            for (int a = 0; a < nx; ++a) H(a, a) += lambda * (G(a, a) + 1e-12);
            ss::Vec step(nx);
            for (int a = 0; a < nx; ++a) step[a] = -g[a];
            if (!ss::chol_solve(H, step)) { lambda *= 4; continue; }
            for (int a = 0; a < nx; ++a) m.x0[a] = x0[a] + step[a];
            const double c2 = warm_mse(m);
            if (std::isfinite(c2) && c2 < cost) {
                const double rel = (cost - c2) / cost;
                cost = c2; lambda = std::max(lambda / 3.0, 1e-12); accepted = true; r.iters = it + 1;
                if (rel < 1e-10) it = 50;
                break;
            }
            m.x0 = x0;
            lambda *= 4;
        }
        if (!accepted) break;
    }
    ss::Vec yh;
    auto rmse = [&](int a, int b) {
        double q = 0;
        for (int k = a; k < b; ++k) { const double e = yh[k] - h.y[k]; q += e * e; }
        return std::sqrt(q / std::max(1, b - a)) * sy;
    };
    double zl = std::numeric_limits<double>::infinity(), zh = -zl;
    r.div_row = esim(m, h, n, false, lo, hi, yh, &zl, &zh);
    r.zhold_lo = zl; r.zhold_hi = zh;
    if (r.div_row < 0) { r.warm_rmse = rmse(0, warm); r.rmse = rmse(warm, n); r.rmse_late = rmse(late, n); }
    // clamp to [lo - c (hi - lo), hi + c (hi - lo)]; c = g_clip_margin for the reported rmseClip
    auto widen = [&](double c, ss::Vec& l2, ss::Vec& h2) {
        l2 = lo; h2 = hi;
        for (int i = 0; i < int(lo.size()); ++i) { const double w = hi[i] - lo[i]; l2[i] -= c * w; h2[i] += c * w; }
    };
    for (double c : {0.0, 0.1, 0.25, 0.5, 1.0}) {
        ss::Vec l2, h2;
        widen(c, l2, h2);
        const int dr = esim(m, h, n, true, l2, h2, yh, nullptr, nullptr);
        r.sweep.push_back({c, dr < 0 ? rmse(warm, n) : NAN, dr < 0 ? rmse(late, n) : NAN, double(dr)});
    }
    ss::Vec lo_c, hi_c;
    widen(g_clip_margin, lo_c, hi_c);
    r.div_row_clip = esim(m, h, n, true, lo_c, hi_c, yh, nullptr, nullptr);
    if (r.div_row_clip < 0) { r.rmse_clip = rmse(warm, n); r.rmse_late_clip = rmse(late, n); }
    if (g_extrap_lin) {
        for (double c : {0.0, 0.1, 0.25, 0.5, 1.0}) {
            ss::Vec l2, h2;
            widen(c, l2, h2);
            const int dr = esim(m, h, n, true, l2, h2, yh, nullptr, nullptr, true);
            r.sweep_lin.push_back({c, dr < 0 ? rmse(warm, n) : NAN, dr < 0 ? rmse(late, n) : NAN, double(dr)});
        }
        for (double cp : {0.1, 0.25, 0.5, 1.0, 2.0}) {
            const int dr = esim(m, h, n, true, lo_c, hi_c, yh, nullptr, nullptr, true, cp);
            r.sweep_cap.push_back({cp, dr < 0 ? rmse(warm, n) : NAN, dr < 0 ? rmse(late, n) : NAN, double(dr)});
        }
        r.div_row_lin = esim(m, h, n, true, lo_c, hi_c, yh, nullptr, nullptr, true, g_extrap_cap);
        if (r.div_row_lin < 0) { r.rmse_lin = rmse(warm, n); r.rmse_late_lin = rmse(late, n); }
    }
    r.ok = std::isfinite(r.rmse) && std::isfinite(r.rmse_late);
    return r;
}


// A8 --score-bounded 1: validation scores (checkpoint choice, fallback) from a simulation in which g is
// bounded outside the model's training range of z (and u with --u-clip), widened by --clip-margin, with
// the same rule as the hold-out evaluation (clamp, or the capped linear extension with --extrap lin).
// The training rows stay inside the range by construction, so only the validation part can change.
ss::Scores2 bounded_sscore(const ss::SModel& m, const ss::Data& d, int te, int ve, double sy) {
    ss::Scores2 s;
    ss::Mat St;
    if (!ss::ssimulate(m, d, te, nullptr, 0, 0, nullptr, nullptr, &St)) return s;
    ss::Vec lo(m.nz, std::numeric_limits<double>::infinity()), hi(m.nz, -std::numeric_limits<double>::infinity());
    for (int k = 0; k < te; ++k)
        for (int i = 0; i < m.nz; ++i) { lo[i] = std::min(lo[i], St(k, i)); hi[i] = std::max(hi[i], St(k, i)); }
    if (g_u_clip) {
        double ul = std::numeric_limits<double>::infinity(), uh = -ul;
        for (int k = 0; k < te; ++k) { ul = std::min(ul, d.u[k]); uh = std::max(uh, d.u[k]); }
        lo.push_back(ul); hi.push_back(uh);
    }
    for (size_t i = 0; i < lo.size(); ++i) { const double w = hi[i] - lo[i]; lo[i] -= g_clip_margin * w; hi[i] += g_clip_margin * w; }
    ss::Vec yh;
    if (esim(m, d, ve, true, lo, hi, yh, nullptr, nullptr, g_extrap_lin, g_extrap_cap) >= 0) return s;
    auto rmse = [&](int a0, int b0) {
        double q = 0;
        for (int k = a0; k < b0; ++k) { const double r = yh[k] - d.y[k]; q += r * r; }
        return std::sqrt(q / std::max(1, b0 - a0)) * sy;
    };
    const int mid = te + (ve - te) / 2;
    s.train = rmse(0, te); s.val = rmse(te, ve); s.va = rmse(te, mid); s.vb = rmse(mid, ve);
    s.ok = std::isfinite(s.val) && std::isfinite(s.train);
    if (!s.ok) s = ss::Scores2{};
    return s;
}

std::string jsweep(const std::vector<std::array<double, 4>>& sw) {
    std::string o = "[";
    for (size_t i = 0; i < sw.size(); ++i)
        o += std::string(i ? "," : "") + "{\"margin\":" + jnum(sw[i][0]) + ",\"rmse\":" + jnum(sw[i][1]) +
             ",\"rmseLate\":" + jnum(sw[i][2]) + ",\"divRow\":" + std::to_string(int(sw[i][3])) + "}";
    return o + "]";
}

std::string jhold(const HoldoutScore& s) {
    std::string lin;
    if (g_extrap_lin)
        lin = ",\"rmseLin\":" + jnum(s.rmse_lin) + ",\"rmseLateLin\":" + jnum(s.rmse_late_lin) +
              ",\"divRowLin\":" + std::to_string(s.div_row_lin) + ",\"extrapCap\":" + jnum(g_extrap_cap) +
              ",\"sweepLin\":" + jsweep(s.sweep_lin) + ",\"sweepCap\":" + jsweep(s.sweep_cap);
    return "{\"rmse\":" + jnum(s.rmse) + ",\"rmseLate\":" + jnum(s.rmse_late) + ",\"warmRmse\":" + jnum(s.warm_rmse) +
           ",\"rmseClip\":" + jnum(s.rmse_clip) + ",\"rmseLateClip\":" + jnum(s.rmse_late_clip) +
           ",\"divRow\":" + std::to_string(s.div_row) + ",\"divRowClip\":" + std::to_string(s.div_row_clip) +
           ",\"clipMargin\":" + jnum(g_clip_margin) + ",\"sweep\":" + jsweep(s.sweep) + lin +
           ",\"zTrain\":[" + jnum(s.ztrain_lo) + "," + jnum(s.ztrain_hi) + "],\"zHoldout\":[" + jnum(s.zhold_lo) + "," +
           jnum(s.zhold_hi) + "],\"x0Iterations\":" + std::to_string(s.iters) + "}";
}

}  // namespace

int main(int argc, char** argv) {
    std::map<std::string, std::string> a;
    for (int i = 1; i + 1 < argc; i += 2) a[std::string(argv[i]).substr(2)] = argv[i + 1];
    auto geti = [&](const char* k, int def) { return a.count(k) ? std::atoi(a[k].c_str()) : def; };
    if (!a.count("data") || !a.count("out") || !a.count("train-end") || !a.count("val-end") || !a.count("nx") || !a.count("nz")) {
        std::cerr << "usage: aegis_ss2 --data est.csv --train-end N --val-end M --nx n --nz z --deg d --seed s --out r.json\n";
        return 2;
    }
    const int te = geti("train-end", 0), ve = geti("val-end", 0), nx = geti("nx", 2), nz = geti("nz", 1);
    const int deg = geti("deg", 3), seed = geti("seed", 1), n_arx = geti("n-arx", 20), hank = geti("hank", 30);
    const int it_lin = geti("iters-lin", 300), it_nl = geti("iters-nl", 1000), it_ref = geti("iters-ref", 300);
    const int top = geti("top", 3);
    ss::GaCfg ga;
    ga.pop = geti("ga-pop", 16); ga.gens = geti("ga-gens", 12); ga.short_iters = geti("short-iters", 15);
    int n_sub_req = geti("n-sub", 4000);
    // A7 --n-sub-frac f: the symbolic search sees max(n-sub, f * train rows) rows (default off).
    const double n_sub_frac = a.count("n-sub-frac") ? std::atof(a["n-sub-frac"].c_str()) : 0.0;
    if (n_sub_frac > 0.0) n_sub_req = std::max(n_sub_req, int(n_sub_frac * te));
    ss::Data d;
    if (!read_csv(a["data"], d.u, d.y) || d.n() < ve || te <= n_arx || ve <= te || nz < 1) {
        std::cerr << "bad data, split or nz\n";
        return 2;
    }
    d.u.resize(ve); d.y.resize(ve);
    double mu = 0, su = 0, my = 0, sy = 0;
    for (int k = 0; k < te; ++k) { mu += d.u[k]; my += d.y[k]; }
    mu /= te; my /= te;
    for (int k = 0; k < te; ++k) { su += (d.u[k] - mu) * (d.u[k] - mu); sy += (d.y[k] - my) * (d.y[k] - my); }
    su = std::sqrt(su / te); sy = std::sqrt(sy / te);
    for (int k = 0; k < ve; ++k) { d.u[k] = (d.u[k] - mu) / su; d.y[k] = (d.y[k] - my) / sy; }

    // Linear backbone (identical to gate 1)
    const auto t0 = std::chrono::steady_clock::now();
    // A5 (experiments/a5/A5_PREREG.md): certified stability of A in every LM stage, u clamp in g.
    ss::g_rho_max = a.count("rho-max") ? std::atof(a["rho-max"].c_str()) : 0.0;
    ss::g_rho_sel = a.count("rho-select") ? std::atof(a["rho-select"].c_str()) : 0.0;
    g_u_clip = geti("u-clip", 0) != 0;
    g_extrap_lin = a.count("extrap") && a["extrap"] == "lin";  // A7
    g_extrap_cap = a.count("extrap-cap") ? std::atof(a["extrap-cap"].c_str()) : -1.0;
    // A8 --score-bounded 1: bounded validation scoring (default off = unchanged behaviour)
    const bool score_bounded = geti("score-bounded", 0) != 0;
    if (score_bounded) { g_clip_margin = a.count("clip-margin") ? std::atof(a["clip-margin"].c_str()) : 0.0; ss::g_score_hook = &bounded_sscore; }
    ss::Model lin = ss::init_linear(d, te, nx, n_arx, std::max(hank, nx + 1));
    int init_scalings = 0;
    if (ss::g_rho_max > 0)
        while (!ss::certify_rho(lin.A, ss::g_rho_max) && init_scalings < 400) { for (double& v : lin.A.a) v *= 0.995; ++init_scalings; }
    const ss::LmResult r_lin = ss::lm_fit(lin, d, 0, te, it_lin);
    const double t_lin = secs(t0);

    // DENSE arm
    const auto t1 = std::chrono::steady_clock::now();
    ss::SModel dense = ss::dense_from_linear(lin, d, te, nz, deg, std::uint64_t(seed));
    std::vector<ss::Vec> ck;
    const ss::LmResult r_den = ss::slm_fit(dense, d, 0, te, it_nl, &ck);
    const ss::Vec dense_last = ck.back();
    ss::SModel tmp = dense;
    tmp.unpack(dense_last);
    const ss::Scores2 s_den_last = ss::sscore(tmp, d, te, ve, sy);
    if (geti("diag-ck", 0) != 0) {  // A8 development diagnostic (stderr only; no effect on the fit or the JSON)
        for (size_t i = 0; i < ck.size(); ++i) {
            tmp.unpack(ck[i]);
            const ss::Scores2 sc = ss::sscore(tmp, d, te, ve, sy);
            ss::Vec yh;
            const int dr = esim(tmp, d, ve, false, {}, {}, yh, nullptr, nullptr);
            std::cerr << "ck " << i << " rho " << ss::spectral_radius(tmp.A) << " cert0999 " << ss::certify_rho(tmp.A, 0.999)
                      << " train " << sc.train << " va " << sc.va << " divRow " << dr << "\n";
        }
    }
    ss::Scores2 s_den;
    const int ck_den = ss::pick_checkpoint(dense, ck, d, te, ve, sy, &s_den);
    const ss::SModel dense_final = dense;      // the reported DENSE model (chosen checkpoint)
    if (ck_den < 0) dense.unpack(dense_last);  // no admissible checkpoint: keep the last iterate for the traces
    // A5 variant 3 (default with --rho-select): the base of the symbolic search is the dense
    // checkpoint chosen WITHOUT the stability condition (exactly the A4 base); stability only
    // decides the final models. --rho-base 1 reproduces variant 2 (stability also for the base).
    if (ss::g_rho_sel > 0.0 && geti("rho-base", 0) == 0) {
        const double rs = ss::g_rho_sel;
        ss::g_rho_sel = 0.0;
        if (ss::pick_checkpoint(dense, ck, d, te, ve, sy, nullptr) < 0) dense.unpack(dense_last);
        ss::g_rho_sel = rs;
    }
    const double t_den = secs(t1);
    ss::SModel sym_final;

    // SYMB arm
    const auto t2 = std::chrono::steady_clock::now();
    std::ostringstream cand_json;
    ss::Scores2 s_sym;
    std::string sym_eq, sym_keys;
    int sym_terms = -1, sym_choice = -1, ga_evals = 0;
    auto symbolic_search = [&](const ss::SModel& dense) {
    ss::Mat S, W;
    cand_json.str("");
    if (ss::ssimulate(dense, d, te, nullptr, 0, 0, nullptr, nullptr, &S, &W)) {
        const int n_sub = std::min(te, n_sub_req);
        const std::vector<ss::Cand> tops =
            ss::memetic_search(dense, d, S, W, n_sub, std::uint64_t(seed) * 1000003ull, ga, top, &ga_evals);
        double best_va = std::numeric_limits<double>::infinity();
        cand_json << "[";
        for (int c = 0; c < int(tops.size()); ++c) {
            ss::SModel m = dense;  // linear part, Cz, Dz, E, F from the dense model
            m.g = tops[c].g;
            m.theta = tops[c].theta;
            std::vector<ss::Vec> ckc;
            const ss::LmResult rr = ss::slm_fit(m, d, 0, te, it_ref, &ckc);
            ss::Scores2 sc;
            const int pick = ss::pick_checkpoint(m, ckc, d, te, ve, sy, &sc);
            std::string keys;
            for (int i = 0; i < nz; ++i) keys += (i ? " | " : "") + ss::chan_key(m.g[i], nz);
            cand_json << (c ? "," : "") << "{\"keys\":" << jstr(keys) << ",\"terms\":" << m.nterms() << ","
                      << (pick >= 0 ? jscores(sc) : jscores(ss::Scores2{})) << ",\"iterations\":" << rr.iterations
                      << ",\"status\":\"" << rr.status << "\",\"checkpoint\":" << pick << "}";
            if (pick >= 0 && sc.va < best_va) {
                best_va = sc.va; s_sym = sc; sym_eq = m.equation(); sym_keys = keys; sym_terms = m.nterms(); sym_choice = c;
                sym_final = m;
            }
        }
        cand_json << "]";
    } else {
        cand_json << "[]";
    }
    };
    symbolic_search(dense);
    // A5 variant 4 (default with --rho-select): rescue. When neither a symbolic candidate nor a
    // dense checkpoint is admissible (stable), the symbolic search is repeated once from the last
    // dense iterate (the variant-2 base). --rho-rescue 0 reproduces variant 3.
    bool rescued = false;
    if (ss::g_rho_sel > 0.0 && geti("rho-base", 0) == 0 && geti("rho-rescue", 1) != 0 && sym_choice < 0 && ck_den < 0) {
        ss::SModel base = dense;
        base.unpack(dense_last);
        symbolic_search(base);  // ga_evals accumulates both searches
        rescued = true;
    }
    const double t_sym = secs(t2);

    // A4: fallback to DENSE when no symbolic candidate is admissible (pre-registered), then
    // evaluation of both final models on the hold-out (normalised with the training statistics).
    const bool fb_enabled = geti("fallback-dense", 0) != 0;
    const bool fallback = fb_enabled && sym_choice < 0 && ck_den >= 0;
    ss::Scores2 s_a4 = s_sym;
    int a4_terms = sym_terms;
    std::string a4_eq = sym_eq;
    if (fallback) { sym_final = dense_final; s_a4 = s_den; a4_terms = dense_final.nterms(); a4_eq = dense_final.equation(); }
    // A9 --noise-ml 1: process-noise model (EKF, concentrated likelihood) fitted jointly with the final
    // models, real exponents included with --ml-exp 1 (ss_ekf.hpp). The test sets are evaluated with the
    // refined noise-free models; the A4/A5 fields above keep the output-error models. Off = unchanged.
    ss::SModel dense_ev = dense_final, sym_ev = sym_final;
    std::string a9_json;
    if (geti("noise-ml", 0) != 0) {
        const int ml_it = geti("ml-iters", 40), ml_th = geti("ml-threads", 1);
        const bool ml_exp = geti("ml-exp", 1) != 0;
        const int ml_nn = geti("ml-nn", 2);
        ss::g_ml_oe_w = a.count("ml-oe") ? std::atof(a["ml-oe"].c_str()) : 0.0;
        ss::g_ml_select_sim = a.count("ml-select") && a["ml-select"] == "sim";
        // A9 v4 --ml-select-file F: checkpoint chosen by the hold-out simulation RMSE on F (rmseLin, the test metric:
        // from sample `warmup`, bounded linear extension), normalised with the training statistics like a hold-out.
        ss::Data hsel;
        const std::string sel_file = a.count("ml-select-file") ? a["ml-select-file"] : "";
        if (!sel_file.empty()) {
            if (!read_csv(sel_file, hsel.u, hsel.y)) { std::cerr << "cannot read selection file\n"; return 2; }
            for (size_t k = 0; k < hsel.u.size(); ++k) { hsel.u[k] = (hsel.u[k] - mu) / su; hsel.y[k] = (hsel.y[k] - my) / sy; }
            g_clip_margin = a.count("clip-margin") ? std::atof(a["clip-margin"].c_str()) : 0.0;
            const int warm = geti("warmup", 50), late = geti("late", 1000);
            ss::g_ml_select_fn = [&, warm, late](const ss::SModel& mm) { return holdout_score(mm, hsel, warm, late, sy, d, te).rmse_lin; };
        }
        auto stage = [&](ss::SModel& m, const char* name) {
            const auto tm = std::chrono::steady_clock::now();
            const ss::Scores2 s0 = ss::sscore(m, d, te, ve, sy);
            const int nex = int(ss::real_exponents(m).size());
            ss::SModel mm = m;
            const ss::MlResult r = ss::ml_fit(mm, d, te, ve, ml_it, ml_th, ml_exp, ml_nn);
            if (r.checkpoint >= 0) m = mm;
            const ss::Scores2 s1 = ss::sscore(m, d, te, ve, sy);
            std::ostringstream o;
            o << "\"" << name << "\":{\"oe\":{\"valSim\":" << jnum(s0.val) << ",\"vbSim\":" << jnum(s0.vb)
              << ",\"nllTrain\":" << jnum(r.nll_train0) << ",\"nllVal\":" << jnum(r.nll_val0) << "},\"ml\":{\"valSim\":" << jnum(s1.val)
              << ",\"vbSim\":" << jnum(s1.vb) << ",\"nllTrain\":" << jnum(r.nll_train) << ",\"nllVal\":" << jnum(r.nll_val)
              << ",\"iterations\":" << r.iterations << ",\"status\":\"" << r.status << "\",\"checkpoint\":" << r.checkpoint
              << ",\"checkpoints\":" << r.checkpoints << ",\"cnInitScale\":" << jnum(r.cn_scale) << ",\"realExponents\":" << nex
              << ",\"rhoEst\":" << jnum(ss::spectral_radius(m.A)) << ",\"An\":[";
            for (size_t i = 0; i < r.noise.An.a.size(); ++i) o << (i ? "," : "") << jnum(r.noise.An.a[i]);
            o << "],\"Cn\":[";
            for (size_t i = 0; i < r.noise.Cn.a.size(); ++i) o << (i ? "," : "") << jnum(r.noise.Cn.a[i]);
            o << "]";
            if (!sel_file.empty()) {
                o << ",\"selTrace\":[";
                for (size_t i = 0; i < r.sel_trace.size(); ++i) o << (i ? "," : "") << jnum(r.sel_trace[i]);
                o << "]";
            }
            o << ",\"equation\":" << jstr(m.equation()) << ",\"seconds\":" << jnum(secs(tm)) << "}}";
            return o.str();
        };
        std::string jd = ck_den >= 0 ? stage(dense_ev, "dense") : "\"dense\":null";
        std::string js = "\"symbolic\":null";
        if (sym_choice >= 0) js = stage(sym_ev, "symbolic");
        else if (fallback) { sym_ev = dense_ev; js = "\"symbolic\":\"fallback (= dense)\""; }
        a9_json = ",\"a9\":{\"iters\":" + std::to_string(ml_it) + ",\"nn\":" + std::to_string(ml_nn) + ",\"oeWeight\":" + jnum(ss::g_ml_oe_w) + ",\"selectSim\":" + (ss::g_ml_select_sim ? "true" : "false") + (sel_file.empty() ? std::string() : ",\"selectFile\":" + jstr(sel_file)) + ",\"fitExponents\":" + (ml_exp ? "true" : "false") + "," + jd + "," + js + "}";
    }
    std::string hold_json;
    if (a.count("holdout")) {
        ss::Data h;
        if (!read_csv(a["holdout"], h.u, h.y)) { std::cerr << "cannot read hold-out\n"; return 2; }
        for (size_t k = 0; k < h.u.size(); ++k) { h.u[k] = (h.u[k] - mu) / su; h.y[k] = (h.y[k] - my) / sy; }
        const int warm = geti("warmup", 50), late = geti("late", 1000);
        g_clip_margin = a.count("clip-margin") ? std::atof(a["clip-margin"].c_str()) : 0.0;
        const auto t3 = std::chrono::steady_clock::now();
        const HoldoutScore hd = ck_den >= 0 ? holdout_score(dense_ev, h, warm, late, sy, d, te) : HoldoutScore{};
        const HoldoutScore hs = (sym_choice >= 0 || fallback) ? holdout_score(sym_ev, h, warm, late, sy, d, te) : HoldoutScore{};
        hold_json = ",\"holdout\":{\"file\":" + jstr(a["holdout"]) + ",\"rows\":" + std::to_string(h.u.size()) +
                    ",\"warmup\":" + std::to_string(warm) + ",\"late\":" + std::to_string(late) + ",\"dense\":" + jhold(hd) +
                    ",\"symbolic\":" + jhold(hs) + ",\"seconds\":" + jnum(secs(t3)) + "}";
    }
    // A7 --holdouts a.csv,b.csv: the same evaluation on further records (same model, no refit).
    if (a.count("holdouts")) {
        const int warm = geti("warmup", 50), late = geti("late", 1000);
        g_clip_margin = a.count("clip-margin") ? std::atof(a["clip-margin"].c_str()) : 0.0;
        std::string list = a["holdouts"], out = ",\"holdouts\":[";
        int cnt = 0;
        for (size_t p = 0; p <= list.size();) {
            size_t q = list.find(',', p);
            if (q == std::string::npos) q = list.size();
            const std::string file = list.substr(p, q - p);
            p = q + 1;
            if (file.empty()) continue;
            ss::Data h;
            if (!read_csv(file, h.u, h.y)) { std::cerr << "cannot read hold-out " << file << "\n"; return 2; }
            for (size_t k = 0; k < h.u.size(); ++k) { h.u[k] = (h.u[k] - mu) / su; h.y[k] = (h.y[k] - my) / sy; }
            const HoldoutScore hd = ck_den >= 0 ? holdout_score(dense_ev, h, warm, late, sy, d, te) : HoldoutScore{};
            const HoldoutScore hs = (sym_choice >= 0 || fallback) ? holdout_score(sym_ev, h, warm, late, sy, d, te) : HoldoutScore{};
            out += std::string(cnt++ ? "," : "") + "{\"file\":" + jstr(file) + ",\"rows\":" + std::to_string(h.u.size()) +
                   ",\"dense\":" + jhold(hd) + ",\"symbolic\":" + jhold(hs) + "}";
        }
        hold_json += out + "]";
    }

    std::ofstream o(a["out"]);
    o << "{\"schema\":\"aegis.ss2/1\",\"data\":" << jstr(a["data"]) << ",\"trainEnd\":" << te << ",\"valEnd\":" << ve
      << ",\"nx\":" << nx << ",\"nz\":" << nz << ",\"deg\":" << deg << ",\"seed\":" << seed << ",\"yStd\":" << jnum(sy)
      << ",\"linear\":{\"iterations\":" << r_lin.iterations << ",\"status\":\"" << r_lin.status << "\",\"seconds\":" << jnum(t_lin) << "}"
      << ",\"dense\":{" << jscores(s_den) << ",\"last\":{" << jscores(s_den_last) << "},\"terms\":" << dense.nterms()
      << ",\"params\":" << dense.nparams() << ",\"iterations\":" << r_den.iterations << ",\"status\":\"" << r_den.status
      << "\",\"checkpoint\":" << ck_den << ",\"checkpoints\":" << ck.size() << ",\"seconds\":" << jnum(t_den)
      << ",\"equation\":" << jstr(dense.equation()) << "}"
      << ",\"symbolic\":{" << jscores(s_sym) << ",\"terms\":" << sym_terms << ",\"choice\":" << sym_choice
      << ",\"keys\":" << jstr(sym_keys) << ",\"equation\":" << jstr(sym_eq) << ",\"gaEvals\":" << ga_evals
      << ",\"seconds\":" << jnum(t_sym) << ",\"candidates\":" << cand_json.str() << "}";
    if (fb_enabled)
        o << ",\"symbolicA4\":{" << jscores(s_a4) << ",\"terms\":" << a4_terms << ",\"fallback\":" << (fallback ? "true" : "false")
          << ",\"equation\":" << jstr(a4_eq) << "}";
    // A5: final models (parameters in canonical order, A spectral radius) for later diagnosis.
    auto jmodel = [&](const ss::SModel& m) {
        if (m.nx <= 0) return std::string("null");
        const ss::Vec th = m.pack();
        std::string t = "[", keys;
        for (size_t i = 0; i < th.size(); ++i) t += (i ? "," : "") + jnum(th[i]);
        for (int i = 0; i < m.nz; ++i) keys += (i ? " | " : "") + ss::chan_key(m.g[i], m.nz);
        return "{\"rhoEst\":" + jnum(ss::spectral_radius(m.A)) + ",\"certified0999\":" +
               (ss::certify_rho(m.A, 0.999) ? "true" : "false") + ",\"keys\":" + jstr(keys) + ",\"params\":" + t + "]}";
    };
    o << ",\"a5\":{\"rhoMax\":" << jnum(ss::g_rho_max) << ",\"rhoSelect\":" << jnum(ss::g_rho_sel) << ",\"uClip\":" << (g_u_clip ? "true" : "false")
      << ",\"rescued\":" << (rescued ? "true" : "false") << ",\"initScalings\":" << init_scalings << ",\"dense\":" << (ck_den >= 0 ? jmodel(dense_final) : "null")
      << ",\"final\":" << ((sym_choice >= 0 || fallback) ? jmodel(sym_final) : "null") << "}";
    if (g_extrap_lin || n_sub_frac > 0.0)  // A7 options in use
        o << ",\"a7\":{\"extrapLin\":" << (g_extrap_lin ? "true" : "false") << ",\"nSubFrac\":" << jnum(n_sub_frac)
          << ",\"nSub\":" << std::min(te, n_sub_req) << "}";
    if (score_bounded)  // A8 option in use
        o << ",\"a8\":{\"scoreBounded\":true,\"clipMargin\":" << jnum(g_clip_margin) << ",\"extrapCap\":" << jnum(g_extrap_cap) << "}";
    o << a9_json << hold_json << "}\n";
    std::cout << "nx=" << nx << " nz=" << nz << " seed=" << seed << " dense vb=" << jnum(s_den.vb) << " symb vb="
              << jnum(s_sym.vb) << " terms " << dense.nterms() << "->" << sym_terms << " (" << t_lin + t_den + t_sym << " s)\n";
    return 0;
}
