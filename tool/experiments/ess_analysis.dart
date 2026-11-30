// E-SS gates 0 and 1 analysis (experiments/ess/ESS_PREREG.md §4–§6). Frozen.
//   dart run tool/experiments/ess_analysis.dart > experiments/ess/ESS_RESULTS.md
import 'dart:convert';
import 'dart:io';

const root = 'experiments/results_ess';
const benches = ['wiener_hammerstein', 'silverbox', 'cascaded_tanks'];
const units = {'wiener_hammerstein': ('mV', 1000.0), 'silverbox': ('mV', 1000.0), 'cascaded_tanks': ('V', 1.0)};
const gate0 = {'wiener_hammerstein': 0.060, 'silverbox': 0.014, 'cascaded_tanks': 0.9};

double median(List<double> v) {
  final s = [...v]..sort();
  if (s.isEmpty) return double.nan;
  return s.length.isOdd ? s[s.length ~/ 2] : (s[s.length ~/ 2 - 1] + s[s.length ~/ 2]) / 2;
}

double num_(dynamic x) => x is num ? x.toDouble() : double.infinity;

/// Correction (2026-11-30, after the first run of this script; see ESS_RESULTS_v0_defeito.md):
/// aegis_ss writes val = null on divergence but leaves train/va/vb = 0. ESS_PREREG.md §4
/// says divergence counts as +inf, so a null val makes train/va/vb +inf (null) as well.
Map<String, dynamic> divergedAsInfinity(Map<String, dynamic> r) {
  for (final k in ['linear', 'nonlinear']) {
    final b = r[k];
    if (b is Map && b['val'] == null) {
      for (final f in ['train', 'va', 'vb']) {
        b[f] = null;
      }
    }
  }
  return r;
}

double a1Val(String b) {
  final v = <double>[];
  final d = Directory('experiments/results_a1/$b');
  for (final f in d.listSync().whereType<File>().where((f) => RegExp(r'run_\d+\.json$').hasMatch(f.path))) {
    final j = jsonDecode(f.readAsStringSync());
    v.add((j['report']['metrics']['validation']['rmseFreeRunOrig'] as num).toDouble());
  }
  return median(v);
}

void main() {
  final out = StringBuffer('# E-SS, portões 0 e 1: resultados (validação)\n\n'
      'Gerado por `tool/experiments/ess_analysis.dart` (ESS_PREREG.md §4–§6). Só `est.csv`; teste e segmentos lacrados não lidos.\n');
  final verdict = <String, String>{};
  final med1 = <String, double>{};
  for (final b in benches) {
    final (u, k) = units[b]!;
    String f(double x) => x.isFinite ? (x * k).toStringAsPrecision(4) : 'div';
    final runs = <String, List<Map<String, dynamic>>>{};
    final dir = Directory('$root/$b');
    if (!dir.existsSync()) continue;
    for (final cd in dir.listSync().whereType<Directory>()) {
      final name = cd.path.split(RegExp(r'[\\/]')).last;
      runs[name] = [
        for (final fl in cd.listSync().whereType<File>().where((x) => RegExp(r'seed_\d+\.json$').hasMatch(x.path)))
          divergedAsInfinity(jsonDecode(fl.readAsStringSync()) as Map<String, dynamic>)
      ];
    }
    final a1 = a1Val(b);
    out.writeln('\n## $b (unidade: $u; A1 validação mediana ${f(a1)})\n');
    // Gate 0: linear per nx (deterministic; take any run of that nx)
    final lin = <int, Map<String, dynamic>>{};
    for (final rs in runs.values) {
      for (final r in rs) {
        lin.putIfAbsent(r['nx'] as int, () => r['linear'] as Map<String, dynamic>);
      }
    }
    final nxs = lin.keys.toList()..sort();
    out.writeln('### Portão 0: base linear\n');
    out.writeln('| nx | treino | V_A | validação | parâmetros | iterações | status | ρ(A) |');
    out.writeln('|---|---|---|---|---|---|---|---|');
    for (final nx in nxs) {
      final l = lin[nx]!;
      out.writeln('| $nx | ${f(num_(l['train']))} | ${f(num_(l['va']))} | ${f(num_(l['val']))} | ${l['params']} | ${l['iterations']} | ${l['status']} | ${num_(l['rho']).toStringAsFixed(4)} |');
    }
    final bestNx = nxs.reduce((x, y) => num_(lin[x]!['va']) <= num_(lin[y]!['va']) ? x : y);
    final g0 = num_(lin[bestNx]!['val']);
    final g0ok = g0 <= gate0[b]!;
    out.writeln('\nnx escolhido por V_A: $bestNx → validação ${f(g0)} $u; limite ${f(gate0[b]!)} → **${g0ok ? 'APROVADO' : 'REPROVADO'}**');
    // Gate 1
    out.writeln('\n### Portão 1: NL-LFR por configuração (10 sementes)\n');
    out.writeln('| configuração | n | divergências | mediana V_A | mediana validação | melhor validação | mediana treino | parâmetros | tempo mediano (s) |');
    out.writeln('|---|---|---|---|---|---|---|---|---|');
    String? best;
    double bestVa = double.infinity;
    final names = runs.keys.toList()..sort();
    for (final name in names) {
      final rs = runs[name]!;
      final va = rs.map((r) => num_(r['nonlinear']?['va'])).toList();
      final vl = rs.map((r) => num_(r['nonlinear']?['val'])).toList();
      final tr = rs.map((r) => num_(r['nonlinear']?['train'])).toList();
      final mva = median(va);
      if (mva < bestVa) { bestVa = mva; best = name; }
      out.writeln('| $name | ${rs.length} | ${vl.where((x) => !x.isFinite).length} | ${f(mva)} | ${f(median(vl))} | '
          '${f(vl.reduce((x, y) => x < y ? x : y))} | ${f(median(tr))} | ${rs.first['nonlinear']?['params']} | '
          '${median(rs.map((r) => num_(r['nonlinear']?['seconds']) + num_(r['linear']?['seconds'])).toList()).toStringAsFixed(1)} |');
    }
    if (best == null) continue;
    final rs = runs[best]!;
    final m = median(rs.map((r) => num_(r['nonlinear']?['val'])).toList());
    med1[b] = m;
    out.writeln('\nConfiguração escolhida por mediana de V_A: **$best** → mediana da validação **${f(m)} $u** '
        '(A1 ${f(a1)}; razão ${(m / a1).toStringAsFixed(3)}); mediana V_B ${f(median(rs.map((r) => num_(r['nonlinear']?['vb'])).toList()))}.');
    final bs = rs.where((r) => num_(r['nonlinear']?['val']).isFinite).toList()
      ..sort((x, y) => num_(x['nonlinear']['val']).compareTo(num_(y['nonlinear']['val'])));
    if (bs.isNotEmpty) out.writeln('β da melhor semente (seed ${bs.first['seed']}): ${bs.first['nonlinear']['beta']}');
    verdict[b] = g0ok ? 'portão 0 ok' : 'portão 0 reprovado';
  }
  out.writeln('\n## Decisão do portão 1 (ESS_PREREG.md §5)\n');
  final wh = med1['wiener_hammerstein'] ?? double.nan, sb = med1['silverbox'] ?? double.nan;
  String d;
  if (wh <= 0.0043 && sb <= 0.000325) {
    d = 'AVANÇAR para o portão 2';
  } else if (wh >= 0.00855) {
    d = 'ABANDONAR a S-1 (voltar a I-1/I-3)';
  } else {
    d = 'AJUSTAR (novo registro)';
  }
  out.writeln('- WH mediana ${(wh * 1000).toStringAsPrecision(4)} mV (avançar ≤ 4,3; abandonar ≥ 8,55)');
  out.writeln('- SB mediana ${(sb * 1000).toStringAsPrecision(4)} mV (não-dano ≤ 0,325)');
  out.writeln('- Portão 0: $verdict');
  out.writeln('\n**Decisão: $d.**');
  stdout.write(out);
}
