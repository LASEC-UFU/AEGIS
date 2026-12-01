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
#include "ss_sym.hpp"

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
    const int n_sub_req = geti("n-sub", 4000);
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
    ss::Model lin = ss::init_linear(d, te, nx, n_arx, std::max(hank, nx + 1));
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
    ss::Scores2 s_den;
    const int ck_den = ss::pick_checkpoint(dense, ck, d, te, ve, sy, &s_den);
    if (ck_den < 0) dense.unpack(dense_last);  // no admissible checkpoint: keep the last iterate for the traces
    const double t_den = secs(t1);

    // SYMB arm
    const auto t2 = std::chrono::steady_clock::now();
    ss::Mat S, W;
    std::ostringstream cand_json;
    ss::Scores2 s_sym;
    std::string sym_eq, sym_keys;
    int sym_terms = -1, sym_choice = -1, ga_evals = 0;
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
            }
        }
        cand_json << "]";
    } else {
        cand_json << "[]";
    }
    const double t_sym = secs(t2);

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
      << ",\"seconds\":" << jnum(t_sym) << ",\"candidates\":" << cand_json.str() << "}}\n";
    std::cout << "nx=" << nx << " nz=" << nz << " seed=" << seed << " dense vb=" << jnum(s_den.vb) << " symb vb="
              << jnum(s_sym.vb) << " terms " << dense.nterms() << "->" << sym_terms << " (" << t_lin + t_den + t_sym << " s)\n";
    return 0;
}
