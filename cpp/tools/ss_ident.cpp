// aegis_ss — E-SS gates 0 and 1 (experiments/ess/ESS_PREREG.md).
// Reads ONLY the estimation CSV (header "u,y"); rows [0, train_end) train,
// [train_end, val_end) validation. Normalisation: z-score with training stats.
// Stage L: linear state-space of order nx (ARX -> Ho–Kalman -> output-error LM).
// Stage N (nz > 0): NL-LFR with nz separable polynomial channels of degree
// 2..deg, initialised from stage L with a seeded random z/E/F, fitted by LM.
// The model is simulated from x0 over train and validation continuously
// (validation starts from the simulated state: pure free run).
//
//   aegis_ss --data est.csv --train-end 16000 --val-end 20000 --nx 6 [--nz 1 --deg 3]
//            [--seed 1] [--n-arx 30] [--hank 40] [--iters-lin 300] [--iters-nl 500] --out r.json
#include "ss_core.hpp"

#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <map>
#include <sstream>
#include <string>

namespace {

bool read_csv(const std::string& path, ss::Vec& u, ss::Vec& y) {
    std::ifstream f(path);
    if (!f) return false;
    std::string line;
    std::getline(f, line);  // header
    while (std::getline(f, line)) {
        if (line.empty()) continue;
        const auto c = line.find(',');
        if (c == std::string::npos) return false;
        u.push_back(std::strtod(line.c_str(), nullptr));
        y.push_back(std::strtod(line.c_str() + c + 1, nullptr));
    }
    return !u.empty();
}

struct Scores { double train = 0, val = 0, va = 0, vb = 0; bool ok = false; };

Scores score(const ss::Model& m, const ss::Data& d, int te, int ve, double sy) {
    Scores s;
    ss::Vec yh;
    if (!ss::simulate(m, d, ve, &yh, 0, 0, nullptr)) return s;
    auto rmse = [&](int a, int b) {
        double q = 0;
        for (int k = a; k < b; ++k) { const double r = yh[k] - d.y[k]; q += r * r; }
        return std::sqrt(q / std::max(1, b - a)) * sy;
    };
    const int mid = te + (ve - te) / 2;
    s.train = rmse(0, te); s.val = rmse(te, ve); s.va = rmse(te, mid); s.vb = rmse(mid, ve);
    s.ok = std::isfinite(s.val);
    return s;
}

std::string jnum(double v) {
    if (!std::isfinite(v)) return "null";
    std::ostringstream o;
    o << std::setprecision(10) << v;
    return o.str();
}

std::string jvec(const ss::Vec& v) {
    std::ostringstream o;
    o << '[';
    for (size_t i = 0; i < v.size(); ++i) o << (i ? "," : "") << jnum(v[i]);
    o << ']';
    return o.str();
}

}  // namespace

int main(int argc, char** argv) {
    std::map<std::string, std::string> a;
    for (int i = 1; i + 1 < argc; i += 2) a[std::string(argv[i]).substr(2)] = argv[i + 1];
    auto geti = [&](const char* k, int def) { return a.count(k) ? std::atoi(a[k].c_str()) : def; };
    if (!a.count("data") || !a.count("out") || !a.count("train-end") || !a.count("val-end") || !a.count("nx")) {
        std::cerr << "usage: aegis_ss --data est.csv --train-end N --val-end M --nx n [--nz z --deg d --seed s] --out r.json\n";
        return 2;
    }
    const int te = geti("train-end", 0), ve = geti("val-end", 0), nx = geti("nx", 2);
    const int nz = geti("nz", 0), deg = geti("deg", 3), seed = geti("seed", 1);
    const int n_arx = geti("n-arx", 20), hank = geti("hank", 30);
    const int it_lin = geti("iters-lin", 300), it_nl = geti("iters-nl", 500);
    ss::Data d;
    if (!read_csv(a["data"], d.u, d.y) || d.n() < ve || te <= n_arx || ve <= te) {
        std::cerr << "bad data or split\n";
        return 2;
    }
    d.u.resize(ve); d.y.resize(ve);  // nothing beyond validation is kept
    double mu = 0, su = 0, my = 0, sy = 0;
    for (int k = 0; k < te; ++k) { mu += d.u[k]; my += d.y[k]; }
    mu /= te; my /= te;
    for (int k = 0; k < te; ++k) { su += (d.u[k] - mu) * (d.u[k] - mu); sy += (d.y[k] - my) * (d.y[k] - my); }
    su = std::sqrt(su / te); sy = std::sqrt(sy / te);
    for (int k = 0; k < ve; ++k) { d.u[k] = (d.u[k] - mu) / su; d.y[k] = (d.y[k] - my) / sy; }

    const auto t0 = std::chrono::steady_clock::now();
    ss::Model lin = ss::init_linear(d, te, nx, n_arx, std::max(hank, nx + 1));
    const Scores s_init = score(lin, d, te, ve, sy);
    const ss::LmResult r_lin = ss::lm_fit(lin, d, 0, te, it_lin);
    const Scores s_lin = score(lin, d, te, ve, sy);
    const double t_lin = std::chrono::duration<double>(std::chrono::steady_clock::now() - t0).count();

    ss::Model fin = lin;
    ss::LmResult r_nl;
    Scores s_nl = s_lin;
    double t_nl = 0;
    if (nz > 0) {
        const auto t1 = std::chrono::steady_clock::now();
        fin = ss::add_nonlinear(lin, d, te, nz, deg, std::uint64_t(seed));
        r_nl = ss::lm_fit(fin, d, 0, te, it_nl);
        s_nl = score(fin, d, te, ve, sy);
        t_nl = std::chrono::duration<double>(std::chrono::steady_clock::now() - t1).count();
    }
    std::ofstream o(a["out"]);
    o << "{\"schema\":\"aegis.ss/1\",\"data\":\"" << a["data"] << "\",\"trainEnd\":" << te << ",\"valEnd\":" << ve
      << ",\"nx\":" << nx << ",\"nz\":" << nz << ",\"deg\":" << deg << ",\"seed\":" << seed << ",\"nArx\":" << n_arx
      << ",\"hank\":" << hank << ",\"yStd\":" << jnum(sy) << ",\"yMean\":" << jnum(my)
      << ",\"init\":{\"train\":" << jnum(s_init.ok ? s_init.train : NAN) << ",\"val\":" << jnum(s_init.ok ? s_init.val : NAN) << "}"
      << ",\"linear\":{\"train\":" << jnum(s_lin.train) << ",\"val\":" << jnum(s_lin.ok ? s_lin.val : NAN)
      << ",\"va\":" << jnum(s_lin.va) << ",\"vb\":" << jnum(s_lin.vb) << ",\"params\":" << lin.nparams()
      << ",\"iterations\":" << r_lin.iterations << ",\"status\":\"" << r_lin.status << "\",\"seconds\":" << jnum(t_lin)
      << ",\"rho\":" << jnum(ss::spectral_radius(lin.A)) << "}";
    if (nz > 0)
        o << ",\"nonlinear\":{\"train\":" << jnum(s_nl.train) << ",\"val\":" << jnum(s_nl.ok ? s_nl.val : NAN)
          << ",\"va\":" << jnum(s_nl.va) << ",\"vb\":" << jnum(s_nl.vb) << ",\"params\":" << fin.nparams()
          << ",\"iterations\":" << r_nl.iterations << ",\"status\":\"" << r_nl.status << "\",\"seconds\":" << jnum(t_nl)
          << ",\"rho\":" << jnum(ss::spectral_radius(fin.A)) << ",\"beta\":" << jvec(fin.beta.a) << "}";
    o << ",\"theta\":" << jvec(fin.pack()) << "}\n";
    std::cout << "nx=" << nx << " nz=" << nz << " deg=" << deg << " seed=" << seed << " linear val=" << s_lin.val
              << (nz > 0 ? " nl val=" + jnum(s_nl.val) : std::string()) << " (" << t_lin + t_nl << " s)\n";
    return 0;
}
