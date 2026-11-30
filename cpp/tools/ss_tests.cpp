// ss_tests — checks for ss_core.hpp (E-SS): sensitivities vs finite differences,
// SVD, exact recovery of a linear system, and recovery of a NL-LFR system.
#include "ss_core.hpp"

#include <cstdio>
#include <random>

static int fails = 0;
#define CHECK(c, msg) do { if (!(c)) { std::printf("FAIL: %s\n", msg); ++fails; } else std::printf("ok: %s\n", msg); } while (0)

static ss::Data make_data(const ss::Model& truth, int n, unsigned seed) {
    ss::Data d;
    std::mt19937_64 rng(seed);
    std::normal_distribution<double> N(0.0, 1.0);
    d.u.resize(n);
    for (double& v : d.u) v = N(rng);
    d.y.assign(n, 0.0);
    ss::Vec yh;
    ss::simulate(truth, d, n, &yh, 0, 0, nullptr);
    d.y = yh;
    return d;
}

int main() {
    // 1. SVD reconstruction
    {
        ss::Mat A(6, 4);
        std::mt19937_64 rng(3);
        std::normal_distribution<double> N(0.0, 1.0);
        for (double& v : A.a) v = N(rng);
        ss::Mat U, V; ss::Vec S;
        ss::svd(A, U, S, V);
        double err = 0;
        for (int i = 0; i < 6; ++i)
            for (int j = 0; j < 4; ++j) {
                double s = 0;
                for (int k = 0; k < 4; ++k) s += U(i, k) * S[k] * V(j, k);
                err = std::max(err, std::abs(s - A(i, j)));
            }
        CHECK(err < 1e-10 && S[0] >= S[1] && S[1] >= S[2], "svd reconstructs A and sorts singular values");
    }
    // 2. Sensitivities vs central finite differences (nonlinear model)
    {
        ss::Model m;
        m.init_shapes(3, 2, 4);
        std::mt19937_64 rng(5);
        std::normal_distribution<double> N(0.0, 0.3);
        m.for_each([&](double& v) { v = N(rng); });
        for (int i = 0; i < 3; ++i) for (int j = 0; j < 3; ++j) m.A(i, j) *= 0.5;
        ss::Data d;
        d.u.resize(60); d.y.assign(60, 0.0);
        for (double& v : d.u) v = N(rng);
        ss::Mat J; ss::Accum acc;
        CHECK(ss::simulate(m, d, 60, nullptr, 10, 60, nullptr, &J), "simulate with jacobian runs");
        const ss::Vec th = m.pack();
        double worst = 0;
        for (size_t c = 0; c < th.size(); ++c) {
            const double h = 1e-6;
            ss::Vec tp = th, tm = th;
            tp[c] += h; tm[c] -= h;
            ss::Model mp = m, mm = m;
            mp.unpack(tp); mm.unpack(tm);
            ss::Vec yp, ym;
            ss::simulate(mp, d, 60, &yp, 0, 0, nullptr);
            ss::simulate(mm, d, 60, &ym, 0, 0, nullptr);
            for (int k = 10; k < 60; ++k) {
                const double fd = (yp[k] - ym[k]) / (2 * h);
                worst = std::max(worst, std::abs(fd - J(k - 10, int(c))) / (1.0 + std::abs(fd)));
            }
        }
        std::printf("   worst relative jacobian error %.3g over %zu params\n", worst, th.size());
        CHECK(worst < 1e-5, "exact sensitivities match finite differences");
    }
    // 3. Linear system recovered exactly (noise-free)
    {
        ss::Model t;
        t.init_shapes(2, 0, 3);
        t.A(0, 0) = 1.5; t.A(0, 1) = -0.7; t.A(1, 0) = 1.0;
        t.B(0, 0) = 1.0; t.C(0, 0) = 0.2; t.C(0, 1) = 0.1; t.D(0, 1) = 0.05;
        ss::Data d = make_data(t, 3000, 7);
        ss::Model m = ss::init_linear(d, 2000, 2, 10, 15);
        ss::lm_fit(m, d, 0, 2000, 200);
        double sd = 0;
        for (int k = 2000; k < 3000; ++k) sd += d.y[k] * d.y[k];
        sd = std::sqrt(sd / 1000);
        const double rel = std::sqrt(ss::mse(m, d, 2000, 3000)) / sd;
        std::printf("   linear relative val rmse %.3g\n", rel);
        CHECK(rel < 1e-6, "linear 2nd-order system recovered (relative val RMSE < 1e-6)");
    }
    // 4. NL-LFR system (cubic feedback, Duffing-like) recovered far better than linear
    {
        ss::Model t;
        t.init_shapes(2, 1, 3);
        t.A(0, 0) = 1.6; t.A(0, 1) = -0.8; t.A(1, 0) = 1.0;
        t.B(0, 0) = 0.5; t.C(0, 0) = 0.3; t.C(0, 1) = 0.1;
        t.Cz(0, 0) = 1.0; t.E(0, 0) = -0.05; t.beta(0, 1) = 1.0;  // w = z^3
        ss::Data d = make_data(t, 4000, 11);
        ss::Model lin = ss::init_linear(d, 3000, 2, 10, 15);
        ss::lm_fit(lin, d, 0, 3000, 300);
        double sd = 0;
        for (int k = 3000; k < 4000; ++k) sd += d.y[k] * d.y[k];
        sd = std::sqrt(sd / 1000);
        const double rl = std::sqrt(ss::mse(lin, d, 3000, 4000)) / sd;
        double best = 1e9;
        for (int s = 1; s <= 5; ++s) {
            ss::Model m = ss::add_nonlinear(lin, d, 3000, 1, 3, s);
            ss::lm_fit(m, d, 0, 3000, 400);
            best = std::min(best, std::sqrt(ss::mse(m, d, 3000, 4000)) / sd);
        }
        std::printf("   linear %.3g, best NL-LFR of 5 %.3g (relative val RMSE)\n", rl, best);
        CHECK(best < 0.1 * rl && best < 1e-3, "NL-LFR recovered (10x better than linear, < 1e-3)");
    }
    std::printf(fails ? "%d FAILED\n" : "all passed\n", fails);
    return fails ? 1 : 0;
}
