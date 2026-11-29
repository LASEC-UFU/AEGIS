// A3 analysis (experiments/a3/A3_PREREG.md §5–§6). Run ONCE, after all A3
// runs are finished and the A3 manifest is committed. Compares cac5 with none
// (both A1 + postProcessGuard), paired by seed, on the test free-run RMSE.
//
//   dart run tool/experiments/a3_analysis.dart > experiments/a3/A3_RESULTS.md
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

const benches = ['wiener_hammerstein', 'silverbox', 'cascaded_tanks'];
const root = 'experiments/results_a3';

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

int actions(Map<String, dynamic> run) {
  final a = run['agent'];
  if (a is Map) {
    for (final k in ['acceptedActions', 'actionsAccepted', 'accepted']) {
      final v = a[k];
      if (v is num) return v.toInt();
      if (v is List) return v.length;
    }
    final l = a['actions'];
    if (l is List) return l.length;
  }
  return 0;
}

double median(List<double> v) {
  final s = [...v]..sort();
  if (s.isEmpty) return double.nan;
  return s.length.isOdd ? s[s.length ~/ 2] : (s[s.length ~/ 2 - 1] + s[s.length ~/ 2]) / 2;
}

/// Exact one-sided Wilcoxon signed-rank p-value for H1: differences < 0.
/// Zeros dropped; ties get mid-ranks. Exact null distribution of W+ by dynamic
/// programming over doubled ranks (integers), equivalent to enumerating the 2^n
/// sign patterns (the A1/A2 analyses enumerate; this is needed for n = 30).
double wilcoxonLess(List<double> d) {
  final x = d.where((v) => v != 0 && !v.isNaN).toList();
  final n = x.length;
  if (n == 0) return 1.0;
  final idx = List.generate(n, (i) => i)..sort((a, b) => x[a].abs().compareTo(x[b].abs()));
  final r2 = List<int>.filled(n, 0); // doubled ranks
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
  var count = 0.0;
  for (var s = 0; s <= w2; s++) {
    count += dp[s];
  }
  return count / math.pow(2, n);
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

List<double> logDiffs(List<double> a, List<double> b) {
  final out = <double>[];
  for (var k = 0; k < a.length; k++) {
    final x = a[k], y = b[k];
    if (x.isInfinite && y.isInfinite) {
      out.add(0);
    } else if (x.isInfinite) {
      out.add(1e9);
    } else if (y.isInfinite) {
      out.add(-1e9);
    } else {
      out.add(math.log(x) - math.log(y));
    }
  }
  return out;
}

void main(List<String> args) {
  if (args.contains('--selftest')) {
    // DP vs brute-force enumeration on small vectors (with ties).
    final rnd = math.Random(1);
    for (var t = 0; t < 200; t++) {
      final n = 1 + rnd.nextInt(12);
      final d = List.generate(n, (_) => (rnd.nextInt(9) - 4) / 2.0);
      final x = d.where((v) => v != 0).toList();
      final m = x.length;
      final idx = List.generate(m, (i) => i)..sort((a, b) => x[a].abs().compareTo(x[b].abs()));
      final ranks = List<double>.filled(m, 0);
      var i = 0;
      while (i < m) {
        var j = i;
        while (j + 1 < m && x[idx[j + 1]].abs() == x[idx[i]].abs()) {
          j++;
        }
        for (var k = i; k <= j; k++) {
          ranks[idx[k]] = (i + j) / 2 + 1;
        }
        i = j + 1;
      }
      var wPlus = 0.0;
      for (var k = 0; k < m; k++) {
        if (x[k] > 0) wPlus += ranks[k];
      }
      var c = 0;
      for (var mask = 0; mask < (1 << m); mask++) {
        var w = 0.0;
        for (var k = 0; k < m; k++) {
          if (mask & (1 << k) != 0) w += ranks[k];
        }
        if (w <= wPlus + 1e-9) c++;
      }
      final brute = m == 0 ? 1.0 : c / (1 << m);
      if ((brute - wilcoxonLess(d)).abs() > 1e-12) {
        stdout.writeln('MISMATCH $d brute=$brute dp=${wilcoxonLess(d)}');
        exit(1);
      }
    }
    stdout.writeln('selftest ok (200 cases)');
    return;
  }
  final out = StringBuffer('# A3: resultados (teste lido uma vez)\n\n'
      'Gerado por `tool/experiments/a3_analysis.dart` (A3_PREREG.md §5–§6). '
      'Limitação: o teste do WH e do SB já havia sido aberto no A1 (A3_PREREG.md §2).\n\n'
      '## cac5 contra none (ambos A1 + postProcessGuard)\n\n');
  out.writeln('| benchmark | pares | mediana teste cac5 | mediana teste none | razão | melhores / piores (teste) | p (Wilcoxon, unilateral) | '
      'divergências teste cac5 / none | mediana validação cac5 / none | p validação (unilateral) | K mediano cac5 / none | '
      'ações aceitas (mediana) | wall mediano s cac5 / none |');
  out.writeln('|---|---|---|---|---|---|---|---|---|---|---|---|---|');
  final pvals = <String, double>{}, ratios = <String, double>{};
  for (final b in benches) {
    final a = load('$root/$b/cac5'), r = load('$root/$b/none');
    final seeds = a.keys.where(r.containsKey).toList()..sort();
    final ta = [for (final s in seeds) testRmse(a[s]!)], tr = [for (final s in seeds) testRmse(r[s]!)];
    final diffs = logDiffs(ta, tr);
    final vd = logDiffs([for (final s in seeds) valRmse(a[s]!)], [for (final s in seeds) valRmse(r[s]!)]);
    final ma = median(ta), mr = median(tr);
    final p = wilcoxonLess(diffs);
    pvals[b] = p;
    ratios[b] = ma / mr;
    double med(Iterable<double> v) => median(v.toList());
    out.writeln('| $b | ${seeds.length} | ${ma.toStringAsPrecision(4)} | ${mr.toStringAsPrecision(4)} | '
        '${(ma / mr).toStringAsFixed(3)} | ${diffs.where((v) => v < 0).length} / ${diffs.where((v) => v > 0).length} | '
        '${p.toStringAsFixed(4)} | '
        '${ta.where((v) => v.isInfinite).length} / ${tr.where((v) => v.isInfinite).length} | '
        '${med(seeds.map((s) => valRmse(a[s]!))).toStringAsPrecision(4)} / ${med(seeds.map((s) => valRmse(r[s]!))).toStringAsPrecision(4)} | '
        '${wilcoxonLess(vd).toStringAsFixed(4)} | '
        '${med(seeds.map((s) => (a[s]!['report']['numParameters'] as num).toDouble()))} / '
        '${med(seeds.map((s) => (r[s]!['report']['numParameters'] as num).toDouble()))} | '
        '${med(seeds.map((s) => actions(a[s]!).toDouble()))} | '
        '${med(seeds.map((s) => (a[s]!['wallSeconds'] as num).toDouble())).toStringAsFixed(0)} / '
        '${med(seeds.map((s) => (r[s]!['wallSeconds'] as num).toDouble())).toStringAsFixed(0)} |');
  }
  const prim = ['wiener_hammerstein', 'silverbox'];
  final h = holmOf({for (final b in prim) b: pvals[b]!});
  out.writeln('\n## Critério principal (WH e SB; razão < 1 e p Holm < 0,05)\n');
  var met = true;
  for (final b in prim) {
    final ok = ratios[b]! < 1.0 && h[b]! < 0.05;
    met = met && ok;
    out.writeln('- $b: razão ${ratios[b]!.toStringAsFixed(3)}, p Holm ${h[b]!.toStringAsFixed(4)} → ${ok ? 'atingido' : 'não atingido'}');
  }
  out.writeln('\n**Critério principal: ${met ? 'ATINGIDO' : 'NÃO ATINGIDO'}.**');
  out.writeln('\n## Secundário: CT (não-dano descritivo: razão ≤ 1,02)\n');
  out.writeln('- cascaded_tanks: razão ${ratios['cascaded_tanks']!.toStringAsFixed(3)}, p ${pvals['cascaded_tanks']!.toStringAsFixed(4)}');
  stdout.write(out);
}
