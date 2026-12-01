// ss2_tests — checks for ss_sym.hpp (E-SS gate 2).
#include "ss_sym.hpp"

#include <cstdio>

static int fails = 0;
#define CHECK(c, msg) do { if (!(c)) { std::printf("FAIL: %s\n", msg); ++fails; } else std::printf("ok: %s\n", msg); } while (0)

static ss::Data noise_input(int n, unsigned seed) {
    ss::Data d;
    std::mt19937_64 rng(seed);
    std::normal_distribution<double> N(0.0, 1.0);
    d.u.resize(n);
    for (double& v : d.u) v = N(rng);
    d.y.assign(n, 0.0);
    return d;
}

static ss::SModel base2(int nz) {
    ss::SModel m;
    m.nx = 2; m.nz = nz;
    m.A = ss::Mat(2, 2); m.B = ss::Mat(2, ss::kNu); m.C = ss::Mat(1, 2); m.D = ss::Mat(1, ss::kNu);
    m.E = ss::Mat(2, nz); m.F = ss::Mat(1, nz); m.Cz = ss::Mat(nz, 2); m.Dz = ss::Mat(nz, ss::kNu);
    m.x0.assign(2, 0.0);
    m.A(0, 0) = 1.6; m.A(0, 1) = -0.8; m.A(1, 0) = 1.0;
    m.B(0, 0) = 0.5; m.C(0, 0) = 0.3; m.C(0, 1) = 0.1;
    return m;
}

int main() {
    // 1. hybrid power: value and derivative (central differences), incl. near 0
    {
        double worst = 0;
        for (double p : {0.5, 1.0, 1.5, 2.0, 2.5, 3.0}) {
            for (double x : {-2.0, -0.3, -1e-4, 0.0, 2e-4, 0.7, 1.9}) {
                double v, dd, vp, vm, tmp;
                ss::hp(x, p, v, dd);
                ss::hp(x + 1e-7, p, vp, tmp);
                ss::hp(x - 1e-7, p, vm, tmp);
                worst = std::max(worst, std::abs((vp - vm) / 2e-7 - dd) / (1 + std::abs(dd)));
            }
        }
        double v, dd;
        ss::hp(-2.0, 1.5, v, dd);
        CHECK(worst < 1e-5 && std::abs(v + std::pow(2.0, 1.5)) < 1e-5, "hybrid power: odd extension and exact derivative");
    }
    // 2. sensitivities of a symbolic model (fractional, tanh, cross term with u, rational) vs FD
    {
        ss::SModel m = base2(2);
        m.Cz(0, 0) = 0.8; m.Cz(1, 1) = 1.1; m.Dz(0, 0) = 0.2; m.Dz(1, 1) = 0.1;
        m.E(0, 0) = -0.05; m.E(1, 1) = 0.03; m.F(0, 0) = 0.02; m.F(0, 1) = -0.01;
        m.g.resize(2);
        m.g[0].t = {ss::Term{{ss::Factor{0, 1.5, ss::kPrimPow}}, false}, ss::Term{{ss::Factor{0, 1.0, ss::kPrimTanh}, ss::Factor{2, 1.0, ss::kPrimPow}}, false},
                    ss::Term{{ss::Factor{0, 2.0, ss::kPrimPow}}, true}};
        m.g[1].t = {ss::Term{{ss::Factor{1, 3.0, ss::kPrimPow}}, false}, ss::Term{{ss::Factor{0, 0.5, ss::kPrimPow}, ss::Factor{1, 1.0, ss::kPrimPow}}, false}};
        m.theta = {0.3, -0.2, 0.15, 0.1, 0.05};
        ss::Data d = noise_input(80, 5);
        ss::Mat J;
        CHECK(ss::ssimulate(m, d, 80, nullptr, 10, 80, nullptr, &J), "symbolic simulate with jacobian runs");
        const ss::Vec th = m.pack();
        double worst = 0;
        for (size_t c = 0; c < th.size(); ++c) {
            ss::Vec tp = th, tm = th;
            tp[c] += 1e-6; tm[c] -= 1e-6;
            ss::SModel mp = m, mm = m;
            mp.unpack(tp); mm.unpack(tm);
            ss::Vec yp, ym;
            ss::ssimulate(mp, d, 80, &yp, 0, 0, nullptr);
            ss::ssimulate(mm, d, 80, &ym, 0, 0, nullptr);
            for (int k = 10; k < 80; ++k) {
                const double fd = (yp[k] - ym[k]) / 2e-6;
                worst = std::max(worst, std::abs(fd - J(k - 10, int(c))) / (1.0 + std::abs(fd)));
            }
        }
        std::printf("   worst relative jacobian error %.3g over %zu params\n", worst, th.size());
        CHECK(worst < 1e-5, "symbolic sensitivities match finite differences");
    }
    // 3. dense-as-symbolic reproduces the gate-1 dense simulation exactly (same parameters)
    {
        ss::Model t;
        t.init_shapes(2, 1, 4);
        t.A(0, 0) = 1.6; t.A(0, 1) = -0.8; t.A(1, 0) = 1.0; t.B(0, 0) = 0.5; t.C(0, 0) = 0.3; t.C(0, 1) = 0.1;
        t.Cz(0, 0) = 1.0; t.E(0, 0) = -0.05; t.F(0, 0) = 0.01; t.beta(0, 0) = 0.2; t.beta(0, 1) = 0.7; t.beta(0, 2) = -0.1;
        ss::Data d = noise_input(500, 9);
        ss::SModel m;
        m.nx = 2; m.nz = 1; m.A = t.A; m.B = t.B; m.C = t.C; m.D = t.D; m.E = t.E; m.F = t.F; m.Cz = t.Cz; m.Dz = t.Dz; m.x0 = t.x0;
        ss::set_dense(m, 4);
        m.theta = t.beta.a;
        ss::Vec y1, y2;
        ss::simulate(t, d, 500, &y1, 0, 0, nullptr);
        ss::ssimulate(m, d, 500, &y2, 0, 0, nullptr);
        double e = 0;
        for (int k = 0; k < 500; ++k) e = std::max(e, std::abs(y1[k] - y2[k]));
        CHECK(e < 1e-12, "dense polynomial in the symbolic representation equals the gate-1 model");
    }
    // 4. genetic search recovers a static symbolic map: w = 0.7*tanh(z1) - 0.2*z1^1.5
    {
        const int n = 3000;
        ss::Mat S(n, 2);
        ss::Vec w(n);
        std::mt19937_64 rng(2);
        std::normal_distribution<double> N(0.0, 1.0);
        for (int k = 0; k < n; ++k) {
            const double z = 1.5 * N(rng);
            S(k, 0) = z; S(k, 1) = N(rng);
            double v15, dd;
            ss::hp(z, 1.5, v15, dd);
            w[k] = 0.7 * std::tanh(z) - 0.2 * v15;
        }
        ss::GaCfg cfg;
        const auto top = ss::ga_channel(S, w, 1, 7, cfg, 3);
        const std::string key = top.empty() ? "" : ss::chan_key(top[0].c, 1);
        std::printf("   best structure: %s (mse %.3g)\n", key.c_str(), top.empty() ? -1.0 : top[0].mse);
        CHECK(!top.empty() && top[0].mse < 1e-12 && key == "N:tanh(z1) + N:z1^1.5", "genetic search recovers tanh(z) and z^1.5");
    }
    // 5. end to end: SS system with saturating feedback; symbolic refinement beats dense degree 3
    {
        ss::SModel truth = base2(1);
        truth.Cz(0, 0) = 1.0; truth.E(0, 0) = -0.3; truth.F(0, 0) = 0.05;
        truth.g.resize(1);
        truth.g[0].t = {ss::Term{{ss::Factor{0, 1.0, ss::kPrimTanh}}, false}};
        truth.theta = {1.0};
        ss::Data d = noise_input(4000, 11);
        for (double& v : d.u) v *= 2.0;
        ss::Vec yh;
        ss::ssimulate(truth, d, 4000, &yh, 0, 0, nullptr);
        d.y = yh;
        ss::Model lin = ss::init_linear(d, 3000, 2, 10, 15);
        ss::lm_fit(lin, d, 0, 3000, 300);
        ss::SModel dense = ss::dense_from_linear(lin, d, 3000, 1, 3, 1);
        std::vector<ss::Vec> ck;
        ss::slm_fit(dense, d, 0, 3000, 400, &ck);
        ss::Scores2 sd;
        ss::pick_checkpoint(dense, ck, d, 3000, 4000, 1.0, &sd);
        ss::Mat S, W;
        ss::ssimulate(dense, d, 3000, nullptr, 0, 0, nullptr, nullptr, &S, &W);
        const auto top = ss::memetic_search(dense, d, S, W, 3000, 3, ss::GaCfg{}, 3);
        double best = 1e9;
        for (const auto& f : top) {
            std::printf("   candidate %s (train mse %.3g)\n", f.key.c_str(), f.mse);
            ss::SModel m = dense;
            m.g = f.g;
            m.theta = f.theta;
            std::vector<ss::Vec> c2;
            ss::slm_fit(m, d, 0, 3000, 300, &c2);
            ss::Scores2 s2;
            if (ss::pick_checkpoint(m, c2, d, 3000, 4000, 1.0, &s2) >= 0) best = std::min(best, s2.vb);
        }
        std::printf("   dense deg3 V_B %.3g, best symbolic V_B %.3g\n", sd.vb, best);
        CHECK(sd.ok && best < sd.vb, "symbolic refinement beats dense polynomial on a saturating system");
    }
    std::printf(fails ? "%d FAILED\n" : "all passed\n", fails);
    return fails ? 1 : 0;
}
