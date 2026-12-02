// A6 analysis (experiments/a6/A6_PREREG.md §5–§6). Frozen with the pre-registration.
//   dart run tool/experiments/a6_analysis.dart            > experiments/a6/A6_RESULTS.md
//   (--root DIR: dry run on development data before any official test is read by AEGIS-SS)
// Statistics are the frozen A4 ones (tool/experiments/a4_analysis.dart, selftest there).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'a4_analysis.dart' show mannWhitneyLess, wilcoxonLess, median, fin, readJson, a1Holdout;

Map<int, Map<String, dynamic>> loadSeeds(String dir) {
  final out = <int, Map<String, dynamic>>{};
  final d = Directory(dir);
  if (!d.existsSync()) return out;
  for (final f in d.listSync().whereType<File>().where((x) => RegExp(r'seed_\d+\.json$').hasMatch(x.path))) {
    final j = readJson(f.path);
    out[(j['seed'] as num).toInt()] = j;
  }
  return out;
}

// A1 validation free-run RMSE (original units) per seed, from the evaluator output.
Map<int, double> a1Val(String path) {
  final out = <int, double>{};
  final f = File(path);
  if (!f.existsSync()) return out;
  for (final line in f.readAsLinesSync().where((l) => l.trim().isNotEmpty)) {
    final j = jsonDecode(line) as Map<String, dynamic>;
    final v = j['result']?['metrics']?['validation'] as Map<String, dynamic>?;
    out[(j['seed'] as num).toInt()] = (v == null || v['freeRunDiverged'] == true) ? double.infinity : fin(v['rmseFreeRunOrig']);
  }
  return out;
}

final seeds = [for (var s = 1; s <= 30; s++) s];
double hold(Map<String, dynamic>? j, String arm, String k) => j == null ? double.infinity : fin(j['holdout']?[arm]?[k]);
double valOf(Map<String, dynamic>? j) => j == null ? double.infinity : fin(j['symbolicA4']?['val']);
double secsOf(Map<String, dynamic> j) =>
    fin(j['linear']?['seconds']) + fin(j['dense']?['seconds']) + fin(j['symbolic']?['seconds']);
List<double> col(Map<int, Map<String, dynamic>> m, String arm, String k) => [for (final s in seeds) hold(m[s], arm, k)];
String mv(double x, double scale) => x.isFinite ? (x * scale).toStringAsPrecision(4) : 'div';
int ndiv(List<double> v) => v.where((x) => x.isInfinite).length;

// seed with the lowest validation score (ties: lowest seed); -1 if none finite
int pickByVal(Map<int, double> val) {
  var best = -1;
  var bv = double.infinity;
  for (final s in seeds) {
    final v = val[s] ?? double.infinity;
    if (v.isFinite && v < bv) { bv = v; best = s; }
  }
  return best;
}

List<double> holm(List<double> p) {
  final idx = List<int>.generate(p.length, (i) => i)..sort((a, b) => p[a].compareTo(p[b]));
  final out = List<double>.filled(p.length, 1.0);
  var run = 0.0;
  for (var r = 0; r < idx.length; r++) {
    run = math.max(run, math.min(1.0, (p.length - r) * p[idx[r]]));
    out[idx[r]] = run;
  }
  return out;
}

void main(List<String> args) {
  final ri = args.indexOf('--root');
  final R = ri >= 0 ? args[ri + 1] : 'experiments/results_a6';
  final out = StringBuffer('# A6: resultados (AEGIS-SS nos testes oficiais, com braço de dados completos)\n\n'
      'Gerado por `tool/experiments/a6_analysis.dart` (A6_PREREG.md §5–§6), uma vez, depois do commit do manifesto. '
      'Medida principal: RMSE de simulação livre a partir da amostra 50, com a limitação pré-registrada (z e u; WH c = 0, '
      'SB c = 0,1); divergência ou ausência de modelo = +∞. "Escolhido" = semente com o menor erro de validação, com o '
      'seu erro de teste.\n');

  final arms = <String, Map<int, Map<String, dynamic>>>{
    for (final a in ['wh_std_test', 'wh_full_test', 'sb_std_arrow', 'sb_full_arrow', 'sb_std_ms', 'sb_full_ms', 'ct_std_test'])
      a: loadSeeds('$R/$a')
  };
  out.writeln('\nExecuções: ${arms.entries.map((e) => '${e.key} ${e.value.length}/30').join('; ')}.');

  String row(String name, List<double> v, List<double> vl, double sel, double scale) =>
      '| $name | ${mv(median(v), scale)} | ${mv(v.reduce(math.min), scale)} | ${mv(v.reduce(math.max), scale)} | '
      '${ndiv(v)} | ${mv(median(vl), scale)} | ${mv(sel, scale)} |';
  const head = '| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) | escolhido pela validação |\n'
      '|---|---|---|---|---|---|---|';

  // per-test block; returns (S5-std values, A1 values) for the confirmatory family
  final fam = <String, List<List<double>>>{};
  void block(String title, String std, String full, String a1name, String unit, double scale) {
    final s = arms[std]!, f = arms[full];
    out.writeln('\n## $title ($unit)\n');
    out.writeln(head);
    double selOf(Map<int, Map<String, dynamic>> m, String arm) {
      final k = pickByVal({for (final x in seeds) x: valOf(m[x])});
      return k < 0 ? double.infinity : hold(m[k], arm, 'rmseClip');
    }
    final vs = col(s, 'symbolic', 'rmseClip');
    out.writeln(row('S5 std', vs, col(s, 'symbolic', 'rmseLateClip'), selOf(s, 'symbolic'), scale));
    out.writeln(row('DENSE std', col(s, 'dense', 'rmseClip'), col(s, 'dense', 'rmseLateClip'), selOf(s, 'dense'), scale));
    if (f != null && f.isNotEmpty) {
      out.writeln(row('S5 full', col(f, 'symbolic', 'rmseClip'), col(f, 'symbolic', 'rmseLateClip'), selOf(f, 'symbolic'), scale));
      out.writeln(row('DENSE full', col(f, 'dense', 'rmseClip'), col(f, 'dense', 'rmseLateClip'), selOf(f, 'dense'), scale));
    }
    List<double> a1v = const [];
    if (a1name.isNotEmpty && File('$R/a1_$a1name.jsonl').existsSync()) {
      final a1 = a1Holdout('$R/a1_$a1name.jsonl');
      final a1L = a1Holdout('$R/a1_${a1name}_late.jsonl');
      a1v = [for (final x in seeds) a1[x] ?? double.infinity];
      final k = pickByVal(a1Val('$R/a1_$a1name.jsonl'));
      out.writeln(row('A1', a1v, [for (final x in seeds) a1L[x] ?? double.infinity], k < 0 ? double.infinity : a1v[k - 1], scale));
      out.writeln('\n- S5 std / A1: razão das medianas ${(median(vs) / median(a1v)).toStringAsFixed(3)}; '
          'Mann–Whitney exato unilateral p = ${mannWhitneyLess(vs, a1v).toStringAsExponential(3)} (sem correção).');
    }
    fam[std] = [vs, a1v];
    out.writeln('- Sem limitação (descritivo): S5 std mediana ${mv(median(col(s, 'symbolic', 'rmse')), scale)}, '
        'divergências ${ndiv(col(s, 'symbolic', 'rmse'))}'
        '${f != null && f.isNotEmpty ? '; S5 full mediana ${mv(median(col(f, 'symbolic', 'rmse')), scale)}, divergências ${ndiv(col(f, 'symbolic', 'rmse'))}' : ''}.');
    for (final e in [MapEntry('std', s), if (f != null && f.isNotEmpty) MapEntry('full', f)]) {
      final m = e.value;
      final fb = m.values.where((j) => j['symbolicA4']?['fallback'] == true).length;
      final rs = m.values.where((j) => j['a5']?['rescued'] == true).length;
      final none = m.values.where((j) => j['a5']?['final'] == null).length;
      final t = median([for (final j in m.values) secsOf(j)]);
      out.writeln('- S5 ${e.key}: recuos para o DENSE $fb/${m.length}; resgates $rs; sem modelo $none; '
          'tempo de treino mediano ${(t / 60).toStringAsFixed(1)} min.');
    }
    if (f != null && f.isNotEmpty) {
      final vf = col(f, 'symbolic', 'rmseClip');
      final dd = [
        for (var i = 0; i < seeds.length; i++)
          (vf[i].isInfinite && vs[i].isInfinite) ? 0.0 : vf[i].isInfinite ? 1e9 : vs[i].isInfinite ? -1e9 : math.log(vf[i] / vs[i])
      ];
      out.writeln('- Full contra std por semente (descritivo): melhores / iguais / piores ${dd.where((x) => x < 0).length} / '
          '${dd.where((x) => x == 0).length} / ${dd.where((x) => x > 0).length}; Wilcoxon unilateral p = '
          '${wilcoxonLess(dd).toStringAsFixed(4)}; razão das medianas ${(median(vf) / median(vs)).toStringAsFixed(3)}.');
    }
  }

  block('WH, `test.csv` (confirmatório)', 'wh_std_test', 'wh_full_test', 'wh_test', 'mV', 1000);
  block('SB, `test_arrow` (confirmatório)', 'sb_std_arrow', 'sb_full_arrow', 'sb_arrow', 'mV', 1000);
  block('SB, `test_multisine` (descritivo: usado no desenvolvimento do A4)', 'sb_std_ms', 'sb_full_ms', 'sb_ms', 'mV', 1000);
  block('CT, `test.csv` (descritivo)', 'ct_std_test', '', '', 'V', 1);

  // reproductions (training is deterministic): V_B identical
  int same(Map<int, Map<String, dynamic>> a, Map<int, Map<String, dynamic>> b) =>
      seeds.where((s) => a[s] != null && b[s] != null && a[s]!['symbolicA4']?['vb'] == b[s]!['symbolicA4']?['vb']).length;
  final devWh = loadSeeds('experiments/results_a5/dev/wiener_hammerstein');
  final conf5 = loadSeeds('experiments/results_a5/confirm/s5');
  out.writeln('\n## Reprodução do treino (V_B idêntico)\n');
  out.writeln('- WH std = desenvolvimento do A5: ${same(arms['wh_std_test']!, devWh)}/${devWh.length}.');
  out.writeln('- SB std (arrow) = S5 do lacre 2: ${same(arms['sb_std_arrow']!, conf5)}/${conf5.length}.');
  out.writeln('- SB std multisine = SB std arrow: ${same(arms['sb_std_ms']!, arms['sb_std_arrow']!)}/30; '
      'SB full multisine = SB full arrow: ${same(arms['sb_full_ms']!, arms['sb_full_arrow']!)}/30.');

  // confirmatory family (Holm over 2)
  final pw = mannWhitneyLess(fam['wh_std_test']![0], fam['wh_std_test']![1]);
  final ps = mannWhitneyLess(fam['sb_std_arrow']![0], fam['sb_std_arrow']![1]);
  final ph = holm([pw, ps]);
  final rw = median(fam['wh_std_test']![0]) / median(fam['wh_std_test']![1]);
  final rs = median(fam['sb_std_arrow']![0]) / median(fam['sb_std_arrow']![1]);
  final okW = rw <= 0.50 && ph[0] < 0.05, okS = rs <= 0.90 && ph[1] < 0.05;
  out.writeln('\n## Critério (A6_PREREG.md §6)\n');
  out.writeln('| condição | razão das medianas | p Holm | resultado |');
  out.writeln('|---|---|---|---|');
  out.writeln('| P1: WH std / A1 ≤ 0,50, p Holm < 0,05 | ${rw.toStringAsFixed(3)} | ${ph[0].toStringAsExponential(3)} | ${okW ? 'CONFIRMADO' : 'NÃO CONFIRMADO'} |');
  out.writeln('| P2: SB arrow std / A1 ≤ 0,90, p Holm < 0,05 | ${rs.toStringAsFixed(3)} | ${ph[1].toStringAsExponential(3)} | ${okS ? 'CONFIRMADO' : 'NÃO CONFIRMADO'} |');

  out.writeln('\n## Literatura (fixada no pré-registro, §6; indicativa, não é teste)\n');
  out.writeln('| teste | referências |');
  out.writeln('|---|---|');
  out.writeln('| WH `test.csv` (mV) | SUBNET 0,241 [C]; NL-LFR 0,30 [S]; PNLSS 0,42 [S]; LSTM (DCE) 1,54 [C]; GP-NARX 12,8 [C]; TAG-GP 23,5 [C]; pNARX 30,5 [C] |');
  out.writeln('| SB arrow completo (mV) | PNLSS 0,26 [S]; GP-NARX (DCE) 0,772 [C]; SUBNET 1,4 [C]; pNARX (DCE) 1,41 [C] |');
  out.writeln('| SB multisine (mV) | SUBNET 0,36 [C]; GP-NARX (DCE) 0,418 [C]; pNARX (DCE) 0,505 [C] |');
  out.writeln('| CT (V) | LTI SS (DCE) 0,600 [C]; pNARX (DCE) 0,417 [C]; CT-SUBNET 0,22 melhor / 0,30 média [C] |');
  stdout.write(out);
}
