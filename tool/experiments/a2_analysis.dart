// A2 analysis (experiments/a2/A2_PREREG.md §5–§6). Run ONCE, after all A2
// runs are finished and the A2 manifest is committed. Compares A2 with A1
// (primary) and with 1.1.0 (secondary), paired by seed, on the test free-run RMSE.
//
//   dart run tool/experiments/a2_analysis.dart > experiments/a2/A2_RESULTS.md
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

const benches = ['wiener_hammerstein', 'silverbox', 'cascaded_tanks'];

Map<int, Map<String, dynamic>> load(String dir) {
  final out = <int, Map<String, dynamic>>{};
  final d = Directory(dir);
  if (!d.existsSync()) return out;
  for (final f in d.listSync().whereType<File>()) {
    final m = RegExp(r'run_(\d+)\.json$').firstMatch(f.path);
    if (m == null) continue;
    out[int.parse(m[1]!)] = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  }
  return out;
}

double testRmse(Map<String, dynamic> run) {
  final t = run['report']?['metrics']?['test'];
  if (t == null) return double.nan;
  if (t['freeRunDiverged'] == true) return double.infinity;
  final v = t['rmseFreeRunOrig'];
  return v is num ? v.toDouble() : double.nan;
}

double valRmse(Map<String, dynamic> run) {
  final v = run['report']?['metrics']?['validation']?['rmseFreeRunOrig'];
  return v is num ? v.toDouble() : double.nan;
}

double median(List<double> v) {
  final s = [...v]..sort();
  if (s.isEmpty) return double.nan;
  return s.length.isOdd ? s[s.length ~/ 2] : (s[s.length ~/ 2 - 1] + s[s.length ~/ 2]) / 2;
}

/// Exact one-sided Wilcoxon signed-rank p-value for H1: differences < 0.
double wilcoxonLess(List<double> d) {
  final x = d.where((v) => v != 0 && !v.isNaN).toList();
  final n = x.length;
  if (n == 0) return 1.0;
  final idx = List.generate(n, (i) => i)..sort((a, b) => x[a].abs().compareTo(x[b].abs()));
  final ranks = List<double>.filled(n, 0);
  var i = 0;
  while (i < n) {
    var j = i;
    while (j + 1 < n && x[idx[j + 1]].abs() == x[idx[i]].abs()) j++;
    for (var k = i; k <= j; k++) ranks[idx[k]] = (i + j) / 2 + 1;
    i = j + 1;
  }
  var wPlus = 0.0;
  for (var k = 0; k < n; k++) if (x[k] > 0) wPlus += ranks[k];
  // P(W+ <= observed) under H0, by enumeration of the 2^n sign patterns.
  var count = 0;
  final total = 1 << n;
  for (var mask = 0; mask < total; mask++) {
    var w = 0.0;
    for (var k = 0; k < n; k++) if (mask & (1 << k) != 0) w += ranks[k];
    if (w <= wPlus + 1e-9) count++;
  }
  return count / total;
}

Map<String, double> holmOf(Map<String, double> p) {
  final prim = p.keys.toList()..sort((a, b) => p[a]!.compareTo(p[b]!));
  final h = <String, double>{};
  for (var k = 0; k < prim.length; k++) {
    h[prim[k]] = math.min(1.0, p[prim[k]]! * (prim.length - k));
    if (k > 0) h[prim[k]] = math.max(h[prim[k]]!, h[prim[k - 1]]!);
  }
  return h;
}

/// Compares arm A2 with a reference, paired by seed. Returns p and median ratio per benchmark.
(Map<String, double>, Map<String, double>) compare(StringBuffer out, String refName, String Function(String) refDir) {
  final pvals = <String, double>{}, ratios = <String, double>{};
  out.writeln('\n## A2 contra $refName\n');
  out.writeln('| benchmark | pares | mediana teste A2 | mediana teste $refName | razão | p (Wilcoxon, unilateral) | '
      'divergências teste A2 / $refName | mediana validação A2 / $refName | p validação (unilateral) | K mediano A2 / $refName | refino aplicado A2 | wall mediano s A2 / $refName |');
  out.writeln('|---|---|---|---|---|---|---|---|---|---|---|---|');
  for (final b in benches) {
    final a2 = load('experiments/results_a2/$b');
    final ref = load(refDir(b));
    final seeds = a2.keys.where(ref.containsKey).toList()..sort();
    final ta = [for (final s in seeds) testRmse(a2[s]!)], tr = [for (final s in seeds) testRmse(ref[s]!)];
    final diffs = <double>[];
    for (var k = 0; k < seeds.length; k++) {
      final x = ta[k], y = tr[k];
      if (x.isInfinite && y.isInfinite) { diffs.add(0); continue; }
      if (x.isInfinite) { diffs.add(1e9); continue; }
      if (y.isInfinite) { diffs.add(-1e9); continue; }
      diffs.add(math.log(x) - math.log(y));
    }
    final vd = [for (final s in seeds) math.log(valRmse(a2[s]!)) - math.log(valRmse(ref[s]!))];
    final ma = median(ta), mr = median(tr);
    final p = wilcoxonLess(diffs);
    pvals[b] = p;
    ratios[b] = ma / mr;
    double med(Iterable<double> v) => median(v.toList());
    final applied = seeds.where((s) => a2[s]!['report']?['postProcessing']?['simulationRefine']?['applied'] == true).length;
    out.writeln('| $b | ${seeds.length} | ${ma.toStringAsPrecision(4)} | ${mr.toStringAsPrecision(4)} | '
        '${(ma / mr).toStringAsFixed(3)} | ${p.toStringAsFixed(4)} | '
        '${ta.where((v) => v.isInfinite).length} / ${tr.where((v) => v.isInfinite).length} | '
        '${med(seeds.map((s) => valRmse(a2[s]!))).toStringAsPrecision(4)} / ${med(seeds.map((s) => valRmse(ref[s]!))).toStringAsPrecision(4)} | '
        '${wilcoxonLess(vd).toStringAsFixed(4)} | '
        '${med(seeds.map((s) => (a2[s]!['report']['numParameters'] as num).toDouble()))} / '
        '${med(seeds.map((s) => (ref[s]!['report']['numParameters'] as num).toDouble()))} | $applied/${seeds.length} | '
        '${med(seeds.map((s) => (a2[s]!['wallSeconds'] as num).toDouble())).toStringAsFixed(0)} / '
        '${med(seeds.map((s) => (ref[s]!['wallSeconds'] as num).toDouble())).toStringAsFixed(0)} |');
  }
  return (pvals, ratios);
}

void main() {
  final out = StringBuffer('# A2: resultados (teste lido uma vez)\n\n'
      'Gerado por `tool/experiments/a2_analysis.dart` (A2_PREREG.md §5–§6). '
      'Limitação: o teste do WH e do SB já havia sido aberto no A1 (A2_PREREG.md §2).\n');
  const prim = ['wiener_hammerstein', 'silverbox'];
  final (pA1, rA1) = compare(out, 'A1', (b) => 'experiments/results_a1/$b');
  final (pRef, rRef) = compare(out, '1.1.0', (b) => 'experiments/results/$b/aegis_full');
  final hA1 = holmOf({for (final b in prim) b: pA1[b]!}), hRef = holmOf({for (final b in prim) b: pRef[b]!});
  out.writeln('\n## Critério principal: A2 contra A1 (WH e SB; razão < 1 e p Holm < 0,05)\n');
  var met = true;
  for (final b in prim) {
    final ok = rA1[b]! < 1.0 && hA1[b]! < 0.05;
    met = met && ok;
    out.writeln('- $b: razão ${rA1[b]!.toStringAsFixed(3)}, p Holm ${hA1[b]!.toStringAsFixed(4)} → ${ok ? 'atingido' : 'não atingido'}');
  }
  out.writeln('\n**Critério principal: ${met ? 'ATINGIDO' : 'NÃO ATINGIDO'}.**');
  out.writeln('\n## Secundário: A2 contra 1.1.0 com o gate do A1 (razão ≤ 0,90 e p Holm < 0,05)\n');
  for (final b in prim) {
    final ok = rRef[b]! <= 0.90 && hRef[b]! < 0.05;
    out.writeln('- $b: razão ${rRef[b]!.toStringAsFixed(3)}, p Holm ${hRef[b]!.toStringAsFixed(4)} → ${ok ? 'atingido' : 'não atingido'}');
  }
  stdout.write(out);
}
