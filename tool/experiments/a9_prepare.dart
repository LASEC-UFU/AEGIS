// A9 development validation from the WH-PN swept-sine measurement (seal 4, experiments/sealed/HOLDOUT_SEAL.md).
//   unzip -p <zip> WienerHammersteinFiles/WH_SineSweepInput_meas.csv > SWEEP.csv   (outside the repo, e.g. scratch)
//   dart run tool/experiments/a9_prepare.dart SWEEP.csv      (checks the member SHA-256 below)
// Rule fixed before reading values: column p = period p (r 1..100, u 101..200, y 201..300, fs 301); period 1 dropped
// (transient); sweep_avg.csv = mean u and mean y over periods 2..100, 64161 rows; no 1-sample shift compensation.
// Reports the residual-noise estimate sd_k(y over periods)/sqrt(99) and per-period deviations (drift check).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';



const out = 'experiments/data/processed/wh_process_noise';
const sweepSha = '956b457620abcd7bd9cfc526aebfc9956846498e644304a331989bae00b1f727';
const nPer = 100, first = 2;

class _DigestSink implements Sink<Digest> {
  Digest? value;
  @override
  void add(Digest d) => value = d;
  @override
  void close() {}
}

Future<void> main(List<String> args) async {
  final src = File(args.single);
  final hashSink = _DigestSink();
  final hasher = sha256.startChunkedConversion(hashSink);
  final u = <double>[], y = <double>[], q = <double>[]; // mean u, mean y, sum of squared deviations of y
  final perSq = List<double>.filled(nPer + 1, 0); // sum over rows of (y_p - mean)^2, filled in a second pass
  var header = true, cols = 0;
  final yAll = <List<double>>[];
  await src.openRead().map((c) {
    hasher.add(c);
    return c;
  }).transform(utf8.decoder).transform(const LineSplitter()).forEach((l) {
    if (l.trim().isEmpty) return;
    final f = l.split(',');
    if (header) {
      header = false;
      cols = f.length;
      return;
    }
    var su = 0.0, sy = 0.0;
    final row = List<double>.filled(nPer + 1, 0);
    for (var k = first; k <= nPer; k++) {
      final uk = double.parse(f[nPer + k - 1]), yk = double.parse(f[2 * nPer + k - 1]);
      su += uk;
      sy += yk;
      row[k] = yk;
    }
    final n = nPer - first + 1;
    final my = sy / n;
    var s2 = 0.0;
    for (var k = first; k <= nPer; k++) s2 += (row[k] - my) * (row[k] - my);
    u.add(su / n);
    y.add(my);
    q.add(s2 / (n - 1));
    row[0] = double.parse(f[2 * nPer]); // period 1 (dropped), drift check only
    yAll.add(row);
  });
  hasher.close();
  const code = 0;
  if (code != 0 || hashSink.value.toString() != sweepSha) {
    stderr.writeln('unzip exit $code or sweep hash mismatch: ${hashSink.value}');
    exit(4);
  }
  if (cols < 3 * nPer || u.length != 64161) {
    stderr.writeln('unexpected shape: $cols columns, ${u.length} rows');
    exit(4);
  }
  for (var i = 0; i < yAll.length; i++) {
    final row = yAll[i];
    for (var k = 0; k <= nPer; k++) perSq[k] += (row[k] - y[i]) * (row[k] - y[i]);
  }
  final n = nPer - first + 1, rows = u.length;
  double rms(List<double> v) => math.sqrt(v.fold(0.0, (a, b) => a + b * b) / v.length);
  final mean = (List<double> v) => v.reduce((a, b) => a + b) / v.length;
  final noiseSd = math.sqrt(q.reduce((a, b) => a + b) / rows); // per-period process+measurement noise (RMS over rows)
  final b = StringBuffer('u,y\n');
  for (var k = 0; k < rows; k++) b.writeln('${u[k]},${y[k]}');
  Directory(out).createSync(recursive: true);
  final path = '$out/sweep_avg.csv';
  File(path).writeAsStringSync(b.toString());
  stdout.writeln('$path: $rows rows, periods $first..$nPer (n = $n), sha256 ${sha256.convert(File(path).readAsBytesSync())}');
  stdout.writeln('sweep member sha256 verified; columns $cols');
  stdout.writeln('u mean ${mean(u).toStringAsFixed(5)} rms ${rms(u).toStringAsFixed(5)} range [${u.reduce(math.min).toStringAsFixed(4)}, ${u.reduce(math.max).toStringAsFixed(4)}]');
  stdout.writeln('y mean ${mean(y).toStringAsFixed(5)} rms ${rms(y).toStringAsFixed(5)} range [${y.reduce(math.min).toStringAsFixed(4)}, ${y.reduce(math.max).toStringAsFixed(4)}]');
  stdout.writeln('per-period y noise (sd over periods, RMS over rows): ${(noiseSd * 1000).toStringAsFixed(3)} mV; '
      'residual in the mean ~ ${(noiseSd / math.sqrt(n) * 1000).toStringAsFixed(3)} mV');
  stdout.writeln('RMS deviation of each period from the mean (mV): '
      '${[for (final k in [0, first, 3, 10, 25, 50, 75, nPer]) 'p${k == 0 ? 1 : k} ${(math.sqrt(perSq[k] / rows) * 1000).toStringAsFixed(2)}'].join(', ')}');
}
