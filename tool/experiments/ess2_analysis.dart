// E-SS gate 2 analysis (experiments/ess/ESS2_PREREG.md §4–§5). Frozen.
//   dart run tool/experiments/ess2_analysis.dart > experiments/ess/ESS2_RESULTS.md
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

const root = 'experiments/results_ess2';
const benches = ['wiener_hammerstein', 'silverbox', 'cascaded_tanks'];
const units = {'wiener_hammerstein': ('mV', 1000.0), 'silverbox': ('mV', 1000.0), 'cascaded_tanks': ('V', 1.0)};
const denseTerms = {'wiener_hammerstein': 8, 'silverbox': 12, 'cascaded_tanks': 4};

double median(List<double> v) {
  final s = [...v]..sort();
  if (s.isEmpty) return double.nan;
  return s.length.isOdd ? s[s.length ~/ 2] : (s[s.length ~/ 2 - 1] + s[s.length ~/ 2]) / 2;
}

/// Score or +inf when null/missing (divergence counts as +inf, ESS2_PREREG.md §4).
double sc(dynamic block, String k) => (block is Map && block[k] is num) ? (block[k] as num).toDouble() : double.infinity;

/// Exact one-sided Wilcoxon signed-rank p for H1: d < 0 (zeros dropped, mid-ranks; DP over doubled ranks).
double wilcoxonLess(List<double> d) {
  final x = d.where((v) => v != 0 && !v.isNaN).toList();
  final n = x.length;
  if (n == 0) return 1.0;
  final idx = List.generate(n, (i) => i)..sort((a, b) => x[a].abs().compareTo(x[b].abs()));
  final r2 = List<int>.filled(n, 0);
  var i = 0;
  while (i < n) {
    var j = i;
    while (j + 1 < n && x[idx[j + 1]].abs() == x[idx[i]].abs()) {
      j++;
    }
    for (var k = i; k <= j; k++) {
      r2[idx[k]] = i + j + 2;
    }
    i = j + 1;
  }
  var w2 = 0;
  for (var k = 0; k < n; k++) {
    if (x[k] > 0) w2 += r2[k];
  }
  final total = r2.fold<int>(0, (a, b) => a + b);
  var dp = List<double>.filled(total + 1, 0)..[0] = 1;
  for (final r in r2) {
    final nx = List<double>.from(dp);
    for (var s = 0; s + r <= total; s++) {
      if (dp[s] != 0) nx[s + r] += dp[s];
    }
    dp = nx;
  }
  var c = 0.0;
  for (var s = 0; s <= w2; s++) {
    c += dp[s];
  }
  return c / math.pow(2, n);
}

double a1Val(String b) {
  final v = <double>[];
  for (final f in Directory('experiments/results_a1/$b').listSync().whereType<File>().where((f) => RegExp(r'run_\d+\.json$').hasMatch(f.path))) {
    v.add((jsonDecode(f.readAsStringSync())['report']['metrics']['validation']['rmseFreeRunOrig'] as num).toDouble());
  }
  return median(v);
}

void main() {
  final out = StringBuffer('# E-SS, portão 2: resultados (validação)\n\n'
      'Gerado por `tool/experiments/ess2_analysis.dart` (ESS2_PREREG.md §4–§5). Só `est.csv`; teste e segmentos lacrados não lidos. '
      'Medida principal: V_B (segunda metade da validação); divergência = +∞.\n');
  final ok = <String, bool>{};
  for (final b in benches) {
    final dir = Directory('$root/$b');
    if (!dir.existsSync()) continue;
    final runs = [
      for (final f in dir.listSync().whereType<File>().where((x) => RegExp(r'seed_\d+\.json$').hasMatch(x.path)))
        jsonDecode(f.readAsStringSync()) as Map<String, dynamic>
    ]..sort((a, b) => (a['seed'] as int).compareTo(b['seed'] as int));
    final (u, k) = units[b]!;
    String f(double x) => x.isFinite ? (x * k).toStringAsPrecision(4) : 'div';
    final dv = runs.map((r) => sc(r['dense'], 'vb')).toList();
    final sv = runs.map((r) => sc(r['symbolic'], 'vb')).toList();
    final diffs = [
      for (var i = 0; i < runs.length; i++)
        (dv[i].isInfinite && sv[i].isInfinite) ? 0.0 : sv[i].isInfinite ? 1e9 : dv[i].isInfinite ? -1e9 : math.log(sv[i]) - math.log(dv[i])
    ];
    final terms = runs.map((r) => ((r['symbolic']['terms'] as num?) ?? -1).toDouble()).where((t) => t >= 0).toList();
    final md = median(dv), ms = median(sv), mt = median(terms);
    final pass = ms <= 1.05 * md && mt <= denseTerms[b]!;
    if (b != 'cascaded_tanks') ok[b] = pass;
    out.writeln('\n## $b (unidade: $u; n = ${runs.length}; A1 validação completa mediana ${f(a1Val(b))})\n');
    out.writeln('| braço | mediana V_B | mediana V_A | mediana validação | mediana treino | melhor V_B | divergências | mediana termos de g |');
    out.writeln('|---|---|---|---|---|---|---|---|');
    for (final (name, key, tt) in [('DENSE', 'dense', denseTerms[b]!.toDouble()), ('SYMB', 'symbolic', mt)]) {
      final vb = runs.map((r) => sc(r[key], 'vb')).toList();
      out.writeln('| $name | ${f(median(vb))} | ${f(median(runs.map((r) => sc(r[key], 'va')).toList()))} | '
          '${f(median(runs.map((r) => sc(r[key], 'val')).toList()))} | ${f(median(runs.map((r) => sc(r[key], 'train')).toList()))} | '
          '${f(vb.reduce(math.min))} | ${vb.where((x) => x.isInfinite).length} | $tt |');
    }
    out.writeln('\nSYMB/DENSE: razão das medianas de V_B ${(ms / md).toStringAsFixed(3)}; '
        'melhores / piores ${diffs.where((x) => x < 0).length} / ${diffs.where((x) => x > 0).length}; '
        'Wilcoxon unilateral (descritivo) p = ${wilcoxonLess(diffs).toStringAsFixed(4)}.');
    if (b != 'cascaded_tanks') {
      out.writeln('Critério (≤ 1,05 × DENSE e termos ≤ ${denseTerms[b]}): **${pass ? 'ATINGIDO' : 'NÃO ATINGIDO'}**.');
    }
    // primitive frequencies in the chosen structures
    var tanh = 0, frac = 0, den = 0, n = 0;
    for (final r in runs) {
      final keys = (r['symbolic']['keys'] ?? '') as String;
      if (keys.isEmpty) continue;
      n++;
      if (keys.contains('tanh')) tanh++;
      if (RegExp(r'\^\d+\.5').hasMatch(keys)) frac++;
      if (keys.contains('D:')) den++;
    }
    out.writeln('Estruturas escolhidas (n = $n): com tanh $tanh, com expoente não inteiro $frac, com denominador $den.');
    final best = runs.where((r) => sc(r['symbolic'], 'vb').isFinite).toList()
      ..sort((x, y) => sc(x['symbolic'], 'vb').compareTo(sc(y['symbolic'], 'vb')));
    if (best.isNotEmpty) {
      out.writeln('\nMelhor semente SYMB (seed ${best.first['seed']}, V_B ${f(sc(best.first['symbolic'], 'vb'))}):\n');
      out.writeln('```\n${best.first['symbolic']['equation']}\n```');
    }
    out.writeln('\nTempo mediano por semente: ${median(runs.map((r) => sc(r['dense'], 'seconds') + sc(r['symbolic'], 'seconds')).toList()).toStringAsFixed(0)} s.');
  }
  final all = ok.length == 2 && ok.values.every((x) => x);
  out.writeln('\n## Decisão do portão 2 (ESS2_PREREG.md §4)\n');
  out.writeln('**${all ? 'ATINGIDO: AEGIS-SS simbólico é o candidato para a confirmação (A4)' : 'NÃO ATINGIDO: candidato = NL-LFR denso, simbólico como leitura (C-1)'}.**');
  stdout.write(out);
}
