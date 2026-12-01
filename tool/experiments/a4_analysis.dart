// A4 analysis (experiments/a4/A4_PREREG.md §5–§6). Frozen with the pre-registration.
//   dart run tool/experiments/a4_analysis.dart            > experiments/a4/A4_RESULTS.md
//   dart run tool/experiments/a4_analysis.dart --selftest
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

const benches = ['wiener_hammerstein', 'silverbox'];

double median(List<double> v) {
  final s = [...v]..sort();
  if (s.isEmpty) return double.nan;
  return s.length.isOdd ? s[s.length ~/ 2] : (s[s.length ~/ 2 - 1] + s[s.length ~/ 2]) / 2;
}

/// Doubled mid-ranks of the pooled sample (ties share the mean rank; +inf ties included).
List<int> doubledRanks(List<double> pooled) {
  final n = pooled.length;
  final idx = List.generate(n, (i) => i)..sort((a, b) => pooled[a].compareTo(pooled[b]));
  final r2 = List<int>.filled(n, 0);
  var i = 0;
  while (i < n) {
    var j = i;
    while (j + 1 < n && pooled[idx[j + 1]] == pooled[idx[i]]) {
      j++;
    }
    for (var k = i; k <= j; k++) {
      r2[idx[k]] = i + j + 2;
    }
    i = j + 1;
  }
  return r2;
}

/// Exact one-sided Mann–Whitney p for H1: x stochastically smaller than y
/// (P[rank sum of x <= observed] under random allocation; DP over doubled mid-ranks).
double mannWhitneyLess(List<double> x, List<double> y) {
  final pooled = [...x, ...y];
  final r2 = doubledRanks(pooled);
  final m = x.length;
  final obs = r2.sublist(0, m).fold<int>(0, (a, b) => a + b);
  final total = r2.fold<int>(0, (a, b) => a + b);
  // dp[k][s] = number of subsets of size k with doubled rank sum s
  var dp = List.generate(m + 1, (_) => List<double>.filled(total + 1, 0));
  dp[0][0] = 1;
  for (final r in r2) {
    for (var k = m; k >= 1; k--) {
      final row = dp[k], prev = dp[k - 1];
      for (var s = total; s >= r; s--) {
        if (prev[s - r] != 0) row[s] += prev[s - r];
      }
    }
  }
  var c = 0.0, all = 0.0;
  for (var s = 0; s <= total; s++) {
    all += dp[m][s];
    if (s <= obs) c += dp[m][s];
  }
  return c / all;
}

/// Exact one-sided Wilcoxon signed-rank p for H1: d < 0 (zeros dropped, mid-ranks).
double wilcoxonLess(List<double> d) {
  final x = d.where((v) => v != 0 && !v.isNaN).toList();
  final n = x.length;
  if (n == 0) return 1.0;
  final r2 = doubledRanks(x.map((v) => v.abs()).toList());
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

double fin(dynamic v) => v is num && v.isFinite ? v.toDouble() : double.infinity;

Map<String, dynamic> readJson(String p) => jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

/// A1 hold-out RMSE per seed from an aegis_evaluate_models JSONL (divergence = +inf).
Map<int, double> a1Holdout(String path) {
  final out = <int, double>{};
  for (final line in File(path).readAsLinesSync().where((l) => l.trim().isNotEmpty)) {
    final j = jsonDecode(line) as Map<String, dynamic>;
    final t = (j['result']?['metrics']?['test']) as Map<String, dynamic>?;
    final seed = (j['seed'] as num).toInt();
    out[seed] = (t == null || t['freeRunDiverged'] == true) ? double.infinity : fin(t['rmseFreeRunOrig']);
  }
  return out;
}

void selftest() {
  // Mann–Whitney: x = {1,2}, y = {3,4}: P(sum <= 3) = 1/6.
  final p1 = mannWhitneyLess([1, 2], [3, 4]);
  // with ties and +inf: x = {1, inf}, y = {inf, 5}
  final p2 = mannWhitneyLess([1, double.infinity], [double.infinity, 5]);
  // brute force for p2: pooled ranks 1:1, 5:2, inf:3.5, inf:3.5 -> doubled 2,4,7,7; obs = 2+7 = 9
  // subsets of size 2: {2,4}=6,{2,7}=9,{2,7}=9,{4,7}=11,{4,7}=11,{7,7}=14 -> P(<=9) = 3/6
  final w = wilcoxonLess([-1, -2, -3, 4]); // ranks 1,2,3,4; W+ = 4 -> subsets with sum <= 4: {},1,2,3,4,12,13 -> 7/16
  stdout.writeln('MW p1 ${p1.toStringAsFixed(6)} (expect 0.166667); MW p2 ${p2.toStringAsFixed(6)} (expect 0.5); '
      'Wilcoxon ${w.toStringAsFixed(6)} (expect 0.4375)');
  final ok = (p1 - 1 / 6).abs() < 1e-12 && (p2 - 0.5).abs() < 1e-12 && (w - 0.4375).abs() < 1e-12;
  stdout.writeln(ok ? 'SELFTEST OK' : 'SELFTEST FAILED');
  exit(ok ? 0 : 1);
}

void main(List<String> args) {
  if (args.contains('--selftest')) selftest();
  final out = StringBuffer('# A4: resultados (confirmação no segmento lacrado)\n\n'
      'Gerado por `tool/experiments/a4_analysis.dart` (A4_PREREG.md §5–§6), uma vez, depois do commit do manifesto. '
      'Medida principal: RMSE de simulação livre no segmento lacrado a partir da amostra 50, unidades originais (mV), AEGIS-SS com z limitado à faixa do treino mais a margem pré-registrada; '
      'divergência = +∞.\n');
  final pRaw = <String, double>{}, ratioA1 = <String, double>{}, ratioDense = <String, double>{};
  for (final b in benches) {
    final ss = <int, Map<String, dynamic>>{};
    for (final f in Directory('experiments/results_a4/ss/$b').listSync().whereType<File>()
        .where((x) => RegExp(r'seed_\d+\.json$').hasMatch(x.path))) {
      final j = readJson(f.path);
      ss[(j['seed'] as num).toInt()] = j;
    }
    final seeds = ss.keys.toList()..sort();
    final a1 = a1Holdout('experiments/results_a4/a1_holdout_$b.jsonl');
    final a1Late = a1Holdout('experiments/results_a4/a1_holdout_${b}_late.jsonl');
    double h(int s, String arm, String k) => fin(ss[s]!['holdout']?[arm]?[k]);
    final sym = [for (final s in seeds) h(s, 'symbolic', 'rmseClip')];
    final den = [for (final s in seeds) h(s, 'dense', 'rmseClip')];
    final symL = [for (final s in seeds) h(s, 'symbolic', 'rmseLateClip')];
    final denL = [for (final s in seeds) h(s, 'dense', 'rmseLateClip')];
    final symRaw = [for (final s in seeds) h(s, 'symbolic', 'rmse')];
    final denRaw = [for (final s in seeds) h(s, 'dense', 'rmse')];
    final margin = ss[seeds.first]!['holdout']?['symbolic']?['clipMargin'];
    final a1v = (a1.keys.toList()..sort()).map((s) => a1[s]!).toList();
    final a1vL = (a1Late.keys.toList()..sort()).map((s) => a1Late[s]!).toList();
    String f(double x) => x.isFinite ? (x * 1000).toStringAsPrecision(4) : 'div';
    final p = mannWhitneyLess(sym, a1v);
    pRaw[b] = p;
    ratioA1[b] = median(sym) / median(a1v);
    ratioDense[b] = median(sym) / median(den);
    final dd = [
      for (var i = 0; i < seeds.length; i++)
        (sym[i].isInfinite && den[i].isInfinite) ? 0.0 : sym[i].isInfinite ? 1e9 : den[i].isInfinite ? -1e9 : math.log(sym[i] / den[i])
    ];
    final fallbacks = seeds.where((s) => ss[s]!['symbolicA4']?['fallback'] == true).length;
    // gate-2 reproducibility: V_B of both arms identical to experiments/results_ess2
    var same = 0, compared = 0;
    for (final s in seeds) {
      final g2 = File('experiments/results_ess2/$b/seed_$s.json');
      if (!g2.existsSync()) continue;
      final j2 = readJson(g2.path);
      compared++;
      if (j2['dense']['vb'] == ss[s]!['dense']['vb'] && j2['symbolic']['vb'] == ss[s]!['symbolic']['vb']) same++;
    }
    out.writeln('\n## $b (SS n = ${seeds.length}; A1 n = ${a1v.length})\n');
    out.writeln('| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) |');
    out.writeln('|---|---|---|---|---|---|');
    for (final (name, v, vl) in [('SYMB (com recuo)', sym, symL), ('DENSE', den, denL), ('A1', a1v, a1vL)]) {
      out.writeln('| $name | ${f(median(v))} | ${f(v.reduce(math.min))} | ${f(v.reduce(math.max))} | '
          '${v.where((x) => x.isInfinite).length} | ${f(median(vl))} |');
    }
    out.writeln('\n- SYMB/A1: razão das medianas ${ratioA1[b]!.toStringAsFixed(3)}; Mann–Whitney exato unilateral p = ${p.toStringAsExponential(3)} '
        '(a partir de 1000: razão ${(median(symL) / median(a1vL)).toStringAsFixed(3)}, p = ${mannWhitneyLess(symL, a1vL).toStringAsExponential(3)}).');
    out.writeln('- SYMB/DENSE (pareado por semente): razão das medianas ${ratioDense[b]!.toStringAsFixed(3)}; melhores / piores '
        '${dd.where((x) => x < 0).length} / ${dd.where((x) => x > 0).length}; Wilcoxon unilateral (descritivo) p = ${wilcoxonLess(dd).toStringAsFixed(4)}.');
    out.writeln('- Recuo para o DENSE: $fallbacks/${seeds.length} sementes. Reprodução do portão 2 (V_B idêntico nos dois braços): $same/$compared.');
    final terms = [for (final s in seeds) ((ss[s]!['symbolicA4']?['terms'] as num?) ?? -1).toDouble()];
    out.writeln('- Mediana de termos de g do SYMB (com recuo): ${median(terms)}.');
    out.writeln('- Margem de limitação de z (A4_PREREG.md §4): $margin. Sem limitação (descritivo): SYMB mediana ${f(median(symRaw))}, divergências ${symRaw.where((x) => x.isInfinite).length}; DENSE mediana ${f(median(denRaw))}, divergências ${denRaw.where((x) => x.isInfinite).length}.');
  }
  // Holm over the two systems
  final order = benches.toList()..sort((a, b) => pRaw[a]!.compareTo(pRaw[b]!));
  final holm = <String, double>{};
  var running = 0.0;
  for (var i = 0; i < order.length; i++) {
    running = math.max(running, math.min(1.0, (order.length - i) * pRaw[order[i]]!));
    holm[order[i]] = running;
  }
  out.writeln('\n## Critério (A4_PREREG.md §6)\n');
  out.writeln('| sistema | SYMB/A1 ≤ 0,90 | p Holm < 0,05 | SYMB ≤ 1,05 × DENSE | resultado |');
  out.writeln('|---|---|---|---|---|');
  var all = true;
  for (final b in benches) {
    final c1 = ratioA1[b]! <= 0.90, c2 = holm[b]! < 0.05, c3 = ratioDense[b]! <= 1.05;
    final ok = c1 && c2 && c3;
    all = all && ok;
    out.writeln('| $b | ${ratioA1[b]!.toStringAsFixed(3)} ${c1 ? '✓' : '✗'} | ${holm[b]!.toStringAsExponential(3)} ${c2 ? '✓' : '✗'} | '
        '${ratioDense[b]!.toStringAsFixed(3)} ${c3 ? '✓' : '✗'} | ${ok ? 'atingido' : 'não atingido'} |');
  }
  out.writeln('\n**Decisão: ${all ? 'CONFIRMADO: o AEGIS-SS simbólico supera o A1 e não perde para o NL-LFR denso no segmento lacrado (WH e SB)' : 'NÃO CONFIRMADO'}.**');
  stdout.write(out);
}
