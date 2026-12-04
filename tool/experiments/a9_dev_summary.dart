// A9 development summary (descriptive): process-noise model (aegis_a9 --noise-ml 1) against the
// output-error models of the same seeds (A8, results_a8/symb). Validation = estimation realizations 9-10
// (decides); test_1 / test_2 = WH-PN official tests, ALREADY OPENED in A8: descriptive only.
//   dart run tool/experiments/a9_dev_summary.dart [dir] [prefix]   (defaults: experiments/results_a9/dev v2_)
import 'dart:io';

import 'a4_analysis.dart' show median, fin, readJson;

String mv(double x) => x.isFinite ? (x * 1000).toStringAsPrecision(4) : 'div';
String f4(double x) => x.isFinite ? x.toStringAsFixed(4) : 'div';

void main(List<String> args) {
  final dir = args.isNotEmpty ? args[0] : 'experiments/results_a9/dev';
  final pre = args.length > 1 ? args[1] : 'v2_';
  final files = Directory(dir).listSync().whereType<File>().where((f) => RegExp('${pre}seed_\\d+\\.json\$').hasMatch(f.path)).toList();
  final out = StringBuffer('# A9: desenvolvimento (modelo de ruído; descritivo)\n\n'
      'Validação (realizações 9–10 da estimação): NLL concentrada por amostra (EKF) e RMSE de simulação sem ruído (V, escala original). '
      'Testes 1 e 2: RMSE de simulação a partir da amostra 50 em mV, com a extensão limitada (M = 0,1); **já abertos no A8: só descritivo**. '
      '"EO" = modelo por erro de saída (A8, mesma semente); "ML" = com o modelo de ruído.\n\n');
  out.writeln('| semente | braço | NLL val EO → ML | sim val EO → ML | ρ(A) ML | expoentes reais | iterações / estado | teste 1 EO → ML | teste 2 EO → ML |');
  out.writeln('|---|---|---|---|---|---|---|---|---|');
  final agg = <String, List<List<double>>>{};
  files.sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final j = readJson(f.path);
    final s = (j['seed'] as num).toInt();
    final a8f = File('experiments/results_a8/symb/seed_$s.json');
    final a8 = a8f.existsSync() ? readJson(a8f.path) : null;
    for (final arm in ['dense', 'symbolic']) {
      final b = j['a9']?[arm];
      if (b is! Map) {
        out.writeln('| $s | $arm | ${b ?? '-'} | | | | | | |');
        continue;
      }
      double h(Map<String, dynamic>? r, int t) {
        final rec = r == null ? null : (t == 0 ? r['holdout'] : (r['holdouts'] as List?)?.first);
        return fin(rec?[arm]?['rmseLin']);
      }
      final oe1 = h(a8, 0), ml1 = h(j, 0), oe2 = h(a8, 1), ml2 = h(j, 1);
      (agg[arm] ??= [[], [], [], []])
        ..[0].add(oe1)
        ..[1].add(ml1)
        ..[2].add(oe2)
        ..[3].add(ml2);
      out.writeln('| $s | ${arm == 'dense' ? 'DENSE' : 'SYMB'} | ${f4(fin(b['oe']['nllVal']))} → ${f4(fin(b['ml']['nllVal']))} | '
          '${mv(fin(b['oe']['valSim']))} → ${mv(fin(b['ml']['valSim']))} | ${f4(fin(b['ml']['rhoEst']))} | ${b['ml']['realExponents']} | '
          '${b['ml']['iterations']} / ${b['ml']['status']} | ${mv(oe1)} → ${mv(ml1)} | ${mv(oe2)} → ${mv(ml2)} |');
    }
  }
  out.writeln('\n| braço | teste 1: mediana EO → ML | teste 2: mediana EO → ML | n |');
  out.writeln('|---|---|---|---|');
  for (final e in agg.entries) {
    out.writeln('| ${e.key} | ${mv(median(e.value[0]))} → ${mv(median(e.value[1]))} | ${mv(median(e.value[2]))} → ${mv(median(e.value[3]))} | ${e.value[0].length} |');
  }
  stdout.write(out);
}
