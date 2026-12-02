// A5 preparation (experiments/a5/A5_PREREG.md).
//   dart run tool/experiments/a5_prepare.dart profile
//       -> amplitude profile of the INPUT only (u; the output is not read) of the
//          never-used WH record ranges [0, 5200) and [184000, 188000), to decide
//          whether they can serve as a sealed segment. Run before the seal.
//   dart run tool/experiments/a5_prepare.dart extract
//       -> experiments/data/processed/silverbox/holdout_a5.csv: the complete
//          Schroeder80mV record (V1 input, V2 output, raw like SNLS80mV, 131 072 rows).
//          Only after the A5 pre-registration commit (run_a5.sh calls it).
// Checks before writing: SilverboxFiles.zip hash as in PROVENANCE.json; the CSV has
// the 4 columns Ovld2, Ovld1, V1, V2 and 131 072 data rows.
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../benchmarks/mat5.dart';

void check(bool ok, String msg) {
  if (!ok) {
    stderr.writeln('CHECK FAILED: $msg');
    exit(1);
  }
}

void main(List<String> args) {
  final cmd = args.isEmpty ? '' : args.first;
  if (cmd == 'profile') {
    final mat = readMat5('experiments/data/raw/wiener_hammerstein/WienerHammerBenchMark.mat');
    final u = mat['uBenchMark']!.vector;
    stdout.writeln('WH record length ${u.length} (input u only)');
    for (final r in [
      [0, 5200],
      [184000, u.length]
    ]) {
      for (var a = r[0]; a < r[1]; a += 1000) {
        final b = (a + 1000 < r[1]) ? a + 1000 : r[1];
        var s = 0.0, mn = double.infinity, mx = -double.infinity;
        for (var k = a; k < b; k++) {
          s += u[k] * u[k];
          if (u[k] < mn) mn = u[k];
          if (u[k] > mx) mx = u[k];
        }
        stdout.writeln('[$a,$b) mean square ${(s / (b - a)).toStringAsFixed(6)} '
            'min ${mn.toStringAsFixed(4)} max ${mx.toStringAsFixed(4)}');
      }
    }
    return;
  }
  if (cmd == 'extract') {
    const zip = 'experiments/data/raw/silverbox/SilverboxFiles.zip';
    final h = sha256.convert(File(zip).readAsBytesSync()).toString();
    check(h == '2398dda503ac4c30f46c7a1ba09d8a8864d001cc71bbeb59f207a054cc592d8c', 'zip hash $h');
    final lines =
        File('experiments/data/raw/silverbox/extracted/SilverboxFiles/Schroeder80mV.csv').readAsLinesSync();
    check(lines.first.replaceAll(' ', '') == '"Ovld2","Ovld1","V1","V2",', 'header ${lines.first}');
    final sb = StringBuffer('u,y\n');
    var n = 0;
    for (final line in lines.skip(1)) {
      if (line.trim().isEmpty) continue;
      final p = line.split(',');
      check(p.length >= 4, 'columns in "$line"');
      final u = double.parse(p[2].trim()), y = double.parse(p[3].trim());
      check(u.isFinite && y.isFinite, 'value in "$line"');
      sb.writeln('${p[2].trim()},${p[3].trim()}');
      n++;
    }
    check(n == 131072, 'rows $n');
    const out = 'experiments/data/processed/silverbox/holdout_a5.csv';
    File(out).writeAsStringSync(sb.toString());
    stdout.writeln('$out rows $n');
    return;
  }
  stderr.writeln('usage: a5_prepare.dart profile|extract');
  exit(2);
}
