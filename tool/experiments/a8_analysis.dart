// A8 analysis (experiments/a8/A8_PREREG.md §5). Frozen with the pre-registration; run once, after the manifest commit.
//   dart run tool/experiments/a8_analysis.dart                      > experiments/a8/A8_RESULTS.md
//   dart run tool/experiments/a8_analysis.dart --dir DIR --dry      (dry run on development data; no criterion verdict)
// Records: main holdout = test_1, holdouts[0] = test_2 (column order of the official test file; A8_PREREG §7). Statistics: the frozen A4 ones
// (tool/experiments/a4_analysis.dart, selftest there); Holm as in a6_analysis.dart.
import 'dart:io';
import 'dart:math' as math;

import 'a4_analysis.dart' show wilcoxonLess, median, fin, readJson;
import 'a6_analysis.dart' show holm, pickByVal, seeds, ndiv;

String mv(double x) => x.isFinite ? (x * 1000).toStringAsPrecision(4) : 'div';

// paired log ratio a/b; both infinite = tie, one infinite = large in its direction (as in A6)
List<double> logRatio(List<double> a, List<double> b) => [
      for (var i = 0; i < a.length; i++)
        (a[i].isInfinite && b[i].isInfinite) ? 0.0 : a[i].isInfinite ? 1e9 : b[i].isInfinite ? -1e9 : math.log(a[i] / b[i])
    ];

void main(List<String> args) {
  final di = args.indexOf('--dir');
  final dir = di >= 0 ? args[di + 1] : 'experiments/results_a8/symb';
  final dry = args.contains('--dry');
  final js = <int, Map<String, dynamic>>{};
  final d = Directory(dir);
  if (d.existsSync()) {
    for (final f in d.listSync().whereType<File>().where((x) => RegExp(r'seed_\d+\.json$').hasMatch(x.path))) {
      final j = readJson(f.path);
      js[(j['seed'] as num).toInt()] = j;
    }
  }
  final out = StringBuffer('# A8: resultados (AEGIS-SS no WH com ruído de processo, lacre 3)\n\n'
      'Gerado por `tool/experiments/a8_analysis.dart` (A8_PREREG.md §5)${dry ? ' — **ENSAIO em dados de desenvolvimento; sem veredito**' : ', uma vez, depois do commit do manifesto'}. '
      'RMSE de simulação livre a partir da amostra 50, em mV; divergência ou ausência de modelo = +∞. '
      '"lin" = extensão linear limitada de g (M = 0,1); "trava" = limitação à faixa do treino (c = 0). '
      '"Escolhido" = semente com o menor erro de validação, com o seu erro de teste.\n');
  out.writeln('\nExecuções: ${js.length}/30 (`$dir`).');
  final caps = {for (final j in js.values) j['holdout']?['symbolic']?['extrapCap']};
  out.writeln('Limite M registrado nos JSON: ${caps.join(', ')}.');
  if (!dry && (caps.length != 1 || caps.first != 0.1)) {
    stderr.writeln('extrapCap differs from the pre-registered 0.1: $caps');
    exit(5);
  }
  final fb = js.values.where((j) => j['symbolicA4']?['fallback'] == true).length;
  final secs = median([for (final j in js.values) fin(j['linear']?['seconds']) + fin(j['dense']?['seconds']) + fin(j['symbolic']?['seconds'])]);
  out.writeln('Recuos para o DENSE: $fb/${js.length}; linhas da busca simbólica: ${js.values.isEmpty ? '-' : js.values.first['a7']?['nSub']}; '
      'treino mediano ${(secs / 60).toStringAsFixed(1)} min.\n');

  Map<String, dynamic>? rec(Map<String, dynamic>? j, int t) =>
      j == null ? null : t == 0 ? j['holdout'] as Map<String, dynamic>? : ((j['holdouts'] as List?)?.elementAtOrNull(0) as Map<String, dynamic>?);
  List<double> col(int t, String arm, String k) => [for (final s in seeds) fin(rec(js[s], t)?[arm]?[k])];
  final selS = pickByVal({for (final s in seeds) s: js[s] == null ? double.infinity : fin(js[s]!['symbolicA4']?['val'])});
  final selD = pickByVal({for (final s in seeds) s: js[s] == null ? double.infinity : fin(js[s]!['dense']?['val'])});

  final tests = ['1 (1ª coluna)', '2 (2ª coluna)'];
  final pQ1 = <double>[], medOk = <bool>[], divOk = <bool>[], rat = <double>[];
  for (var t = 0; t < 2; t++) {
    final files = {for (final j in js.values) (rec(j, t)?['file'] as String?)?.split(RegExp(r'[\\/]')).last};
    out.writeln('\n## Teste ${tests[t]} (`${files.join(', ')}`)\n');
    out.writeln('| braço | mediana | melhor | pior | divergências | mediana (a partir de 1000) | escolhido pela validação |');
    out.writeln('|---|---|---|---|---|---|---|');
    void row(String name, String arm, String k, String kl, int sel) {
      final v = col(t, arm, k), vl = col(t, arm, kl);
      out.writeln('| $name | ${mv(median(v))} | ${mv(v.reduce(math.min))} | ${mv(v.reduce(math.max))} | ${ndiv(v)} | '
          '${mv(median(vl))} | ${sel < 0 ? 'div' : mv(v[sel - 1])} |');
    }
    row('**SYMB-lin**', 'symbolic', 'rmseLin', 'rmseLateLin', selS);
    row('SYMB-trava', 'symbolic', 'rmseClip', 'rmseLateClip', selS);
    row('**DENSE-trava**', 'dense', 'rmseClip', 'rmseLateClip', selD);
    row('DENSE-lin', 'dense', 'rmseLin', 'rmseLateLin', selD);
    row('SYMB sem limitação', 'symbolic', 'rmse', 'rmseLate', selS);
    final sl = col(t, 'symbolic', 'rmseLin'), dt = col(t, 'dense', 'rmseClip'), st = col(t, 'symbolic', 'rmseClip');
    final q = logRatio(sl, dt);
    pQ1.add(wilcoxonLess(q));
    medOk.add(median(sl) <= median(dt));
    divOk.add(ndiv(sl) <= 2);
    rat.add(median(sl) / median(dt));
    final c = logRatio(sl, st);
    out.writeln('\n- SYMB-lin contra DENSE-trava por semente: melhores / iguais / piores ${q.where((x) => x < 0).length} / '
        '${q.where((x) => x == 0).length} / ${q.where((x) => x > 0).length}; razão das medianas ${rat.last.toStringAsFixed(3)}; '
        'Wilcoxon unilateral p = ${pQ1.last.toStringAsExponential(3)} (sem correção).');
    out.writeln('- SYMB-lin contra SYMB-trava (descritivo): melhores / iguais / piores ${c.where((x) => x < 0).length} / '
        '${c.where((x) => x == 0).length} / ${c.where((x) => x > 0).length}; Wilcoxon unilateral p = ${wilcoxonLess(c).toStringAsFixed(4)}.');
    // official metric over all samples, recomposed for the unbounded simulation only (the JSON has the first-50 RMSE only there)
    final all = [
      for (final s in seeds)
        (() {
          final h = rec(js[s], t)?['symbolic'];
          final n = fin(rec(js[s], t)?['rows']), w = fin(h?['warmRmse']), r = fin(h?['rmse']);
          return (n.isFinite && w.isFinite && r.isFinite) ? math.sqrt((50 * w * w + (n - 50) * r * r) / n) : double.infinity;
        })()
    ];
    out.writeln('- Métrica oficial sobre todas as amostras (SYMB sem limitação, recomposta): mediana ${mv(median(all))}, '
        'divergências ${ndiv(all)}.');
  }

  final ph = holm(pQ1);
  out.writeln('\n## Critério (A8_PREREG.md §5)\n');
  out.writeln('| condição | teste 1 | teste 2 | resultado |');
  out.writeln('|---|---|---|---|');
  final q1 = medOk[0] && medOk[1] && ph[0] < 0.05 && ph[1] < 0.05;
  final q2 = divOk[0] && divOk[1];
  String v(bool ok) => dry ? '(ensaio)' : ok ? 'CONFIRMADO' : 'NÃO CONFIRMADO';
  out.writeln('| Q1: mediana SYMB-lin ≤ DENSE-trava e p Holm < 0,05 | razão ${rat[0].toStringAsFixed(3)}, p ${ph[0].toStringAsExponential(3)} | '
      'razão ${rat[1].toStringAsFixed(3)}, p ${ph[1].toStringAsExponential(3)} | ${v(q1)} |');
  out.writeln('| Q2: SYMB-lin com ≤ 2/30 divergências | ${ndiv(col(0, 'symbolic', 'rmseLin'))} | ${ndiv(col(1, 'symbolic', 'rmseLin'))} | ${v(q2)} |');

  out.writeln('\n## Literatura (fixada no pré-registro; indicativa, não é teste)\n');
  out.writeln('Não está documentado qual coluna do arquivo de teste é o multisine e qual é a varredura (A8_PREREG §7). '
      'A correspondência entre os testes 1 e 2 e as colunas abaixo é desconhecida.\n');
  out.writeln('| método | varredura | multisine |');
  out.writeln('|---|---|---|');
  out.writeln('| SMC temperado (Svensson et al., MSSP 2018) [R] | 0,014 (unidade não declarada; provavelmente V, ou seja 14 mV) | 0,015 |');
  out.writeln('| Deep SSM VAE-RNN (Gedon et al. 2020) [R] | 0,050 | 0,059 |');
  stdout.write(out);
}
