// A4 preparation (experiments/a4/A4_PREREG.md).
//   dart run tool/experiments/a4_prepare.dart config
//       -> experiments/a4/a1_config_<b>.json (report.config of A1 run 1; used by
//          aegis_evaluate_models to re-evaluate the A1 models without refit)
//   dart run tool/experiments/a4_prepare.dart extract
//       -> experiments/data/processed/<b>/holdout_a4.csv (the sealed segments of
//          experiments/sealed/HOLDOUT_SEAL.md). Only after the A4 pre-registration commit.
// Before writing a segment, the extractor checks the index alignment on the already
// open estimation data (the est.csv rows must match the same source at the same
// offsets); it aborts otherwise.
import 'dart:convert';
import 'dart:io';

const benches = ['wiener_hammerstein', 'silverbox'];

List<List<String>> rows(String path, {int? maxLines}) {
  final out = <List<String>>[];
  var n = 0;
  for (final line in File(path).readAsLinesSync()) {
    if (maxLines != null && n++ >= maxLines) break;
    final p = line.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    if (p.isEmpty || double.tryParse(p.first) == null) continue; // header
    out.add(p);
  }
  return out;
}

void writeCsv(String path, List<List<String>> r) {
  final sb = StringBuffer('u,y\n');
  for (final x in r) {
    sb.writeln('${x[0]},${x[1]}');
  }
  File(path).writeAsStringSync(sb.toString());
}

void check(bool ok, String msg) {
  if (!ok) {
    stderr.writeln('ALIGNMENT CHECK FAILED: $msg');
    exit(1);
  }
}

void main(List<String> args) {
  final cmd = args.isEmpty ? '' : args.first;
  if (cmd == 'config') {
    for (final b in benches) {
      final run = jsonDecode(File('experiments/results_a1/$b/run_1.json').readAsStringSync()) as Map<String, dynamic>;
      final cfg = Map<String, dynamic>.from(run['report']['config'] as Map);
      File('experiments/a4/a1_config_$b.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(cfg));
      stdout.writeln('experiments/a4/a1_config_$b.json');
    }
  } else if (cmd == 'extract') {
    // WH: est_full.csv = official train [5200,105200); sealed = its rows [60000,100000).
    final est = rows('experiments/data/processed/wiener_hammerstein/est.csv');
    final full = rows('experiments/data/processed/wiener_hammerstein/est_full.csv');
    check(full.length == 100000, 'WH est_full rows ${full.length}');
    for (var i = 0; i < est.length; i++) {
      check(est[i][0] == full[i][0] && est[i][1] == full[i][1], 'WH row $i');
    }
    writeCsv('experiments/data/processed/wiener_hammerstein/holdout_a4.csv', full.sublist(60000, 100000));
    // SB: SNLS80mV.csv (V1, V2); est = [40650,60650); sealed = multisine [60650,105712).
    final raw = rows('experiments/data/raw/silverbox/extracted/SilverboxFiles/SNLS80mV.csv');
    final sbEst = rows('experiments/data/processed/silverbox/est.csv');
    final sbTest = rows('experiments/data/processed/silverbox/test_multisine.csv');
    for (var i = 0; i < sbEst.length; i++) {
      check(double.parse(sbEst[i][0]) == double.parse(raw[40650 + i][0]) &&
          double.parse(sbEst[i][1]) == double.parse(raw[40650 + i][1]), 'SB est row $i');
    }
    check(double.parse(sbTest.first[0]) == double.parse(raw[105712][0]), 'SB test start');
    writeCsv('experiments/data/processed/silverbox/holdout_a4.csv', raw.sublist(60650, 105712));
    stdout.writeln('WH 40000 rows, SB ${105712 - 60650} rows written (alignment checks passed)');
  } else {
    stderr.writeln('usage: a4_prepare.dart config|extract');
    exit(2);
  }
}
