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
    // Deviations (A8_PREREG §7, recorded in the journal): the header is "r,,u,,y,,fs," (two unnamed columns
    // per signal, as in the estimation file); the length rule (sweep = 64161 rows) failed, all four columns
    // have 16384 rows; neither the README, the official description nor the public loader states the order.
    // Positional rule, fixed without looking at signal values: test_1 = (u col 2, y col 4),
    // test_2 = (u col 3, y col 5). The confirmatory criteria are symmetric in the two tests.
    check(head.length >= 6 && head[0] == 'r' && head[2] == 'u' && head[4] == 'y' && head[1].isEmpty && head[3].isEmpty && head[5].isEmpty,
        'unexpected header layout');
    List<double> c(int j) => [for (final row in r.sublist(1)) if (row.length > j && row[j].trim().isNotEmpty) double.parse(row[j])];
    final u1 = c(2), u2 = c(3), y1 = c(4), y2 = c(5);
    check(u1.length == y1.length && u2.length == y2.length, 'column lengths');
    writeCsv('$out/test_1.csv', u1, y1);
    writeCsv('$out/test_2.csv', u2, y2);
    return;
  }
  stderr.writeln('usage: a8_prepare.dart estimation|extract');
  exit(2);
}
