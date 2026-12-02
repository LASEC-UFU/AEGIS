// A5 analysis (experiments/a5/A5_PREREG.md §5–§6). Frozen with the pre-registration.
//   dart run tool/experiments/a5_analysis.dart            > experiments/a5/A5_RESULTS.md
//   (--confirm DIR: dry run on development data before the seal is opened)
// Statistics are the frozen A4 ones (tool/experiments/a4_analysis.dart, selftest there).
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

double hold(Map<String, dynamic> j, String arm, String k) => fin(j['holdout']?[arm]?[k]);
String mv(double x) => x.isFinite ? (x * 1000).toStringAsPrecision(4) : 'div';
int bad(List<double> v, double ref) => v.where((x) => !x.isFinite || x > 2 * ref).length;

String row(String name, List<double> v, List<double> vl) =>
    '| $name | ${mv(median(v))} | ${mv(v.reduce(math.min))} | ${mv(v.reduce(math.max))} | '
    '${v.where((x) => x.isInfinite).length} | ${mv(median(vl))} |';

void main(List<String> args) {
  // --confirm DIR only for the dry run on development data before the seal is opened.
  final ci = args.indexOf('--confirm');
  final C = ci >= 0 ? args[ci + 1] : 'experiments/results_a5/confirm';
  final out = StringBuffer('# A5: resultados (estabilidade certificada de A e limitação de u)\n\n'
      'Gerado por `tool/experiments/a5_analysis.dart` (A5_PREREG.md §5–§6), uma vez, depois do commit do manifesto. '
      'Medida principal: RMSE de simulação livre a partir da amostra 50, em mV, com a limitação pré-registrada '
      '(z no S4; z e u no S5); divergência ou ausência de modelo = +∞.\n');

  // ── Silverbox, seal 2 (confirmatory) ──
  final s5 = loadSeeds('$C/s5');
  final s4 = loadSeeds('$C/s4');
  final seeds = (s5.keys.toList()..sort());
  final a1 = a1Holdout('$C/a1_holdout_silverbox.jsonl');
  final a1L = a1Holdout('$C/a1_holdout_silverbox_late.jsonl');
  final v5 = [for (final s in seeds) hold(s5[s]!, 'symbolic', 'rmseClip')];
  final v5L = [for (final s in seeds) hold(s5[s]!, 'symbolic', 'rmseLateClip')];
  final d5 = [for (final s in seeds) hold(s5[s]!, 'dense', 'rmseClip')];
  final d5L = [for (final s in seeds) hold(s5[s]!, 'dense', 'rmseLateClip')];
  final v4 = [for (final s in seeds) s4.containsKey(s) ? hold(s4[s]!, 'symbolic', 'rmseClip') : double.infinity];
  final v4L = [for (final s in seeds) s4.containsKey(s) ? hold(s4[s]!, 'symbolic', 'rmseLateClip') : double.infinity];
  final v4raw = [for (final s in seeds) s4.containsKey(s) ? hold(s4[s]!, 'symbolic', 'rmse') : double.infinity];
  final v5raw = [for (final s in seeds) hold(s5[s]!, 'symbolic', 'rmse')];
  final a1v = (a1.keys.toList()..sort()).map((s) => a1[s]!).toList();
  final a1vL = (a1L.keys.toList()..sort()).map((s) => a1L[s]!).toList();

  out.writeln('\n## Silverbox, lacre 2 (Schroeder80mV), confirmatório\n');
  out.writeln('S5 n = ${seeds.length}; S4 n = ${s4.length}; A1 n = ${a1v.length}.\n');
  out.writeln('| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) |');
  out.writeln('|---|---|---|---|---|---|');
  out.writeln(row('S5 (A5: SYMB, estável certificado, z e u limitados)', v5, v5L));
  out.writeln(row('S4 (A4: SYMB com recuo, z limitado)', v4, v4L));
  out.writeln(row('DENSE do S5', d5, d5L));
  out.writeln(row('A1', a1v, a1vL));

  final ref = median(v4);
  final c1 = v5.every((x) => x.isFinite);
  final c2 = median(v5) <= 1.05 * ref;
  final b5 = bad(v5, ref), b4 = bad(v4, ref);
  final c3 = b5 <= b4;
  final ratioA1 = median(v5) / median(a1v);
  final pA1 = mannWhitneyLess(v5, a1v);
  final r1 = ratioA1 <= 0.90, r2 = pA1 < 0.05;
  final dd = [
    for (var i = 0; i < seeds.length; i++)
      (v5[i].isInfinite && v4[i].isInfinite) ? 0.0 : v5[i].isInfinite ? 1e9 : v4[i].isInfinite ? -1e9 : math.log(v5[i] / v4[i])
  ];
  out.writeln('\n- S5/S4 por semente: melhores / iguais / piores ${dd.where((x) => x < 0).length} / '
      '${dd.where((x) => x == 0).length} / ${dd.where((x) => x > 0).length}; Wilcoxon unilateral (descritivo) p = '
      '${wilcoxonLess(dd).toStringAsFixed(4)}.');
  out.writeln('- Sem limitação nenhuma (descritivo): S5 mediana ${mv(median(v5raw))}, divergências '
      '${v5raw.where((x) => x.isInfinite).length}; S4 mediana ${mv(median(v4raw))}, divergências ${v4raw.where((x) => x.isInfinite).length}.');
  out.writeln('- S5/A1: razão das medianas ${ratioA1.toStringAsFixed(3)}; Mann–Whitney exato unilateral p = ${pA1.toStringAsExponential(3)} '
      '(a partir de 1000: razão ${(median(v5L) / median(a1vL)).toStringAsFixed(3)}, p = ${mannWhitneyLess(v5L, a1vL).toStringAsExponential(3)}).');
  out.writeln('- S5/DENSE do S5: razão das medianas ${(median(v5) / median(d5)).toStringAsFixed(3)}.');
  final fb5 = seeds.where((s) => s5[s]!['symbolicA4']?['fallback'] == true).length;
  final none5 = seeds.where((s) => s5[s]!['a5']?['final'] == null).length;
  out.writeln('- S5: recuos para o DENSE $fb5/${seeds.length}; sem modelo admissível $none5/${seeds.length}.');
  // reproductions: S4 = A4 training (V_B), S5 = development variant 3 training (V_B)
  var rep4 = 0, n4 = 0, rep5 = 0, n5 = 0;
  for (final s in seeds) {
    final a4 = File('experiments/results_a4/ss/silverbox/seed_$s.json');
    if (a4.existsSync() && s4.containsKey(s)) {
      n4++;
      if (readJson(a4.path)['symbolicA4']?['vb'] == s4[s]!['symbolicA4']?['vb']) rep4++;
    }
    final dv = File('experiments/results_a5/dev/silverbox/seed_$s.json');
    if (dv.existsSync()) {
      n5++;
      if (readJson(dv.path)['symbolicA4']?['vb'] == s5[s]!['symbolicA4']?['vb']) rep5++;
    }
  }
  out.writeln('- Reprodução do treino (V_B idêntico): S4 = A4 $rep4/$n4; S5 = desenvolvimento $rep5/$n5.');

  out.writeln('\n### Critério (A5_PREREG.md §6)\n');
  out.writeln('| condição | valor | atingida |');
  out.writeln('|---|---|---|');
  out.writeln('| C1: nenhuma divergência no S5 | ${v5.where((x) => x.isInfinite).length} divergências | ${c1 ? '✓' : '✗'} |');
  out.writeln('| C2: mediana S5 ≤ 1,05 × mediana S4 | ${(median(v5) / ref).toStringAsFixed(3)} | ${c2 ? '✓' : '✗'} |');
  out.writeln('| C3: casos ruins (> 2 × mediana S4 ou divergência) S5 ≤ S4 | $b5 contra $b4 | ${c3 ? '✓' : '✗'} |');
  out.writeln('| R1: mediana S5 / A1 ≤ 0,90 | ${ratioA1.toStringAsFixed(3)} | ${r1 ? '✓' : '✗'} |');
  out.writeln('| R2: Mann–Whitney S5 < A1, p < 0,05 | ${pA1.toStringAsExponential(3)} | ${r2 ? '✓' : '✗'} |');
  out.writeln('\n**Decisão sobre a mudança (C1–C3): ${c1 && c2 && c3 ? 'CONFIRMADA' : 'NÃO CONFIRMADA'}.** '
      '**Replicação do A4 contra o A1 num registro novo (R1–R2): ${r1 && r2 ? 'REPLICADA' : 'NÃO REPLICADA'}.**');

  // ── WH, A4 segment (descriptive, development) ──
  final w5 = loadSeeds('experiments/results_a5/dev/wiener_hammerstein');
  final w4 = loadSeeds('experiments/results_a4/ss/wiener_hammerstein');
  final ws = (w5.keys.toList()..sort());
  if (ws.isNotEmpty) {
    final x5 = [for (final s in ws) hold(w5[s]!, 'symbolic', 'rmseClip')];
    final x5L = [for (final s in ws) hold(w5[s]!, 'symbolic', 'rmseLateClip')];
    final x4 = [for (final s in ws) w4.containsKey(s) ? hold(w4[s]!, 'symbolic', 'rmseClip') : double.infinity];
    final x4L = [for (final s in ws) w4.containsKey(s) ? hold(w4[s]!, 'symbolic', 'rmseLateClip') : double.infinity];
    out.writeln('\n## WH, segmento do A4 (já aberto): descritivo, é o próprio desenvolvimento\n');
    out.writeln('| braço | mediana (a partir de 50) | melhor | pior | divergências | mediana (a partir de 1000) |');
    out.writeln('|---|---|---|---|---|---|');
    out.writeln(row('S5 (variante 4)', x5, x5L));
    out.writeln(row('S4 (A4)', x4, x4L));
    final r4 = median(x4);
    out.writeln('\n- Casos ruins (> 2 × mediana S4 ou divergência): S5 ${bad(x5, r4)}, S4 ${bad(x4, r4)}.');
  }
  stdout.write(out);
}
