// A7 development summary (descriptive, open data only): clamp vs linear extension of g,
// per arm and evaluation record; and the full-data search fraction (item 2).
//   dart run tool/experiments/a7_dev_summary.dart [results dir]   > experiments/a7/A7_DEV.md
import 'dart:io';

import 'a4_analysis.dart' show median, fin, readJson;

String mv(double x) => x.isFinite ? (x * 1000).toStringAsPrecision(4) : 'div';
int ndiv(List<double> v) => v.where((x) => x.isInfinite).length;

void main(List<String> args) {
  final R = args.isNotEmpty ? args[0] : 'experiments/results_a7/dev2';
  final out = StringBuffer('# A7: desenvolvimento (dados já abertos; descritivo)\n\n'
      'Gerado por `tool/experiments/a7_dev_summary.dart`. RMSE de simulação livre a partir da amostra 50, em mV; '
      'divergência = +∞. "trava" = limitação de z e u à faixa do treino ± c (A5/A6); "linear" = extensão de g pela '
      'tangente na borda (A7, `--extrap lin`), com a mesma margem.\n');
  for (final arm in ['sb_std', 'wh_std', 'sb_full', 'wh_full']) {
    final d = Directory('$R/$arm');
    if (!d.existsSync()) continue;
    final js = [
      for (final f in d.listSync().whereType<File>().where((x) => RegExp(r'seed_\d+\.json$').hasMatch(x.path))) readJson(f.path)
    ]..sort((a, b) => (a['seed'] as num).compareTo(b['seed'] as num));
    if (js.isEmpty) continue;
    out.writeln('\n## $arm (n = ${js.length})\n');
    final fb = js.where((j) => j['symbolicA4']?['fallback'] == true).length;
    final secs = median([for (final j in js) fin(j['linear']?['seconds']) + fin(j['dense']?['seconds']) + fin(j['symbolic']?['seconds'])]);
    final nsub = js.first['a7']?['nSub'];
    out.writeln('- Recuos para o DENSE: $fb/${js.length}; linhas da busca simbólica: $nsub; treino mediano ${(secs / 60).toStringAsFixed(1)} min.');
    final cands = [for (final j in js) ...((j['symbolic']?['candidates'] as List?) ?? const [])];
    out.writeln('- Candidatos divergentes no início do refinamento: '
        '${cands.where((c) => c['status'] == 'diverged_at_start').length}/${cands.length}.\n');
    // evaluation records: main holdout + extra
    final recs = <String, List<Map<String, dynamic>?>>{};
    String name(String f) => f.split(RegExp(r'[\\/]')).last;
    for (final j in js) {
      final h = j['holdout'] as Map<String, dynamic>?;
      if (h != null) (recs[name(h['file'] as String)] ??= []).add(h);
      for (final e in ((j['holdouts'] as List?) ?? const [])) (recs[name(e['file'] as String)] ??= []).add(e as Map<String, dynamic>);
    }
    out.writeln('| registro | braço | sem limitação | trava (c registrado) | linear (c registrado) | trava: melhor c | linear: c = 0 / 0,1 / 0,25 / 0,5 / 1 | linear limitado, M = 0,1 / 0,25 / 0,5 / 1 / 2 |');
    out.writeln('|---|---|---|---|---|---|---|---|');
    for (final e in recs.entries) {
      for (final a in ['symbolic', 'dense']) {
        List<double> col(String k) => [for (final h in e.value) fin(h?[a]?[k])];
        List<double> sw(String key, int i) => [
              for (final h in e.value)
                (() {
                  final s = h?[a]?[key] as List?;
                  return s == null || s.length <= i ? double.infinity : fin(s[i]['rmse']);
                })()
            ];
        final raw = col('rmse'), cl = col('rmseClip'), li = col('rmseLin');
        final lin = [for (var i = 0; i < 5; i++) sw('sweepLin', i)];
        final clp = [for (var i = 0; i < 5; i++) sw('sweep', i)];
        final cap = [for (var i = 0; i < 5; i++) sw('sweepCap', i)];
        var bi = 0;
        for (var i = 1; i < 5; i++) if (median(clp[i]) < median(clp[bi])) bi = i;
        const cs = ['0', '0,1', '0,25', '0,5', '1'];
        out.writeln('| ${e.key} | ${a == 'symbolic' ? 'SYMB' : 'DENSE'} | ${mv(median(raw))} (${ndiv(raw)} div) | '
            '${mv(median(cl))} (${ndiv(cl)} div) | ${mv(median(li))} (${ndiv(li)} div) | '
            'c = ${cs[bi]}: ${mv(median(clp[bi]))} | ${[for (final l in lin) '${mv(median(l))}/${ndiv(l)}'].join(' · ')} | '
            '${[for (final l in cap) '${mv(median(l))}/${ndiv(l)}'].join(' · ')} |');
      }
    }
  }
  stdout.write(out);
}
