// A8 data preparation, Wiener–Hammerstein with process noise (seal 3, experiments/sealed/HOLDOUT_SEAL.md).
//   dart run tool/experiments/a8_prepare.dart estimation   (estimation data only; allowed before the pre-registration)
//   dart run tool/experiments/a8_prepare.dart extract      (official test; only after the A8 pre-registration commit,
//                                                           called by experiments/a8/run_a8.sh)
// Rules fixed before any fit (user decision: concatenate the realizations):
//   est.csv = realizations 1..10 of WH_EstimationExample (u_i, y_i; r ignored), in file order, 8192 rows each;
//   training = realizations 1..8 (65 536 rows), validation = 9..10 (16 384 rows); no 1-sample shift compensation.
import 'dart:io';

import 'package:crypto/crypto.dart';

const raw = 'experiments/data/raw/wh_process_noise';
const out = 'experiments/data/processed/wh_process_noise';
const zipSha = '8f3aa4d96784567cbd62598c5456d52263899e392d0cfd54a4e37abe369fbf25';
const estSha = 'eb382a7a6cdbe95464f9717a732cc932b0d0ce2748908a59201131d225345fbd';
const testSha = '18bc1f2836dba5768c7d079dd213ac10e6c3e7a11306652e072f45ebd6a86963';

void check(bool ok, String what) {
  if (!ok) {
    stderr.writeln('check failed: $what');
    exit(4);
  }
}

String sha(List<int> b) => sha256.convert(b).toString();

List<List<String>> rows(String text) =>
    [for (final l in text.split(RegExp(r'\r?\n'))) if (l.trim().isNotEmpty) l.split(',')];

void writeCsv(String path, List<double> u, List<double> y) {
  final b = StringBuffer('u,y\n');
  for (var k = 0; k < u.length; k++) b.writeln('${u[k]},${y[k]}');
  File(path).writeAsStringSync(b.toString());
  stdout.writeln('$path: ${u.length} rows, sha256 ${sha(File(path).readAsBytesSync())}');
}

void main(List<String> args) {
  Directory(out).createSync(recursive: true);
  check(sha(File('$raw/WienerHammersteinFiles.zip').readAsBytesSync()) == zipSha, 'zip hash');
  if (args.isNotEmpty && args[0] == 'estimation') {
    final bytes = File('$raw/WH_EstimationExample.csv').readAsBytesSync();
    check(sha(bytes) == estSha, 'estimation csv hash');
    final r = rows(String.fromCharCodes(bytes));
    check(r.first[0] == '"r"' && r.first[10] == '"u"' && r.first[20] == '"y"', 'estimation header');
    final data = r.sublist(1);
    check(data.length == 8192, 'estimation rows ${data.length}');
    final u = <double>[], y = <double>[];
    for (var i = 0; i < 10; i++) {
      for (final row in data) {
        u.add(double.parse(row[10 + i]));
        y.add(double.parse(row[20 + i]));
      }
    }
    writeCsv('$out/est.csv', u, y);
    return;
  }
  if (args.isNotEmpty && args[0] == 'extract') {
    final res = Process.runSync('unzip', ['-p', '$raw/WienerHammersteinFiles.zip', 'WienerHammersteinFiles/WH_TestDataset.csv'],
        stdoutEncoding: null);
    final bytes = res.stdout as List<int>;
    check(sha(bytes) == testSha, 'test csv hash');
    final r = rows(String.fromCharCodes(bytes));
    final head = [for (final h in r.first) h.replaceAll('"', '').trim()];
    stdout.writeln('test header: ${head.join(' | ')}');
    // Expected (benchmark description): a multisine and a swept sine, input and output each.
    // Deviation (A8_PREREG §2, recorded in the journal): the header is "r,,u,,y,,fs," (two unnamed columns
    // per signal, as in the estimation file), so names alone cannot tell the multisine from the sweep.
    // Structural rule fixed without looking at signal values: within the u pair (columns 2-3) and the y pair
    // (4-5), the sweep is the column with exactly 64161 filled rows (one swept-sine period, README item 4);
    // the other is the multisine. Only column lengths are printed; any other layout stops here.
    check(head.length >= 6 && head[0] == 'r' && head[2] == 'u' && head[4] == 'y' && head[1].isEmpty && head[3].isEmpty && head[5].isEmpty,
        'unexpected header layout');
    int filled(int j) => r.sublist(1).where((row) => row.length > j && row[j].trim().isNotEmpty).length;
    final lens = [for (var j = 2; j < 6; j++) filled(j)];
    stdout.writeln('filled rows, columns 2..5: ${lens.join(', ')}');
    const sweepLen = 64161;
    check([lens[0], lens[1]].where((n) => n == sweepLen).length == 1, 'u pair: no single column of $sweepLen rows');
    final uSw = lens[0] == sweepLen ? 2 : 3, uMs = 5 - uSw;
    final ySw = uSw + 2, yMs = uMs + 2;
    List<double> c(int j) => [for (final row in r.sublist(1)) if (row.length > j && row[j].trim().isNotEmpty) double.parse(row[j])];
    final um = c(uMs), ym = c(yMs), us = c(uSw), ys = c(ySw);
    check(um.length == ym.length && us.length == ys.length && us.length == sweepLen, 'column lengths');
    writeCsv('$out/test_multisine.csv', um, ym);
    writeCsv('$out/test_sweep.csv', us, ys);
    return;
  }
  stderr.writeln('usage: a8_prepare.dart estimation|extract');
  exit(2);
}
