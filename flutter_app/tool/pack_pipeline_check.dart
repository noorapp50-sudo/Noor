// Real test of the pack pipeline against the published release: fetch part of
// the file, stop, resume with a Range request, check the sha256 of the whole
// file, then unpack it. Run: dart run tool/pack_pipeline_check.dart
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

const url =
    'https://github.com/noorapp50-sudo/noor-builds/releases/download/assets-v1/noor-qcf-fonts-v1.zip';
const want =
    '0984041824ab8df01c30e511b122f2d0bb3e3acf50fb5d282848de3e27ba1e28';
const total = 52930433;

Future<int> fetch(File part, {int? stopAfter}) async {
  final start = part.existsSync() ? part.lengthSync() : 0;
  final req = http.Request('GET', Uri.parse(url));
  if (start > 0) req.headers['Range'] = 'bytes=$start-';
  final res = await http.Client().send(req);
  stdout.writeln('  HTTP ${res.statusCode} from byte $start');
  final sink = part.openSync(mode: FileMode.append);
  var got = start;
  await for (final chunk in res.stream) {
    sink.writeFromSync(chunk);
    got += chunk.length;
    if (stopAfter != null && got >= stopAfter) break;
  }
  sink.closeSync();
  return got;
}

Future<void> main() async {
  final dir = Directory.systemTemp.createTempSync('noorpack');
  final part = File('${dir.path}/pack.zip');

  var sw = Stopwatch()..start();
  final first = await fetch(part, stopAfter: 8000000);
  stdout.writeln('partial: $first bytes in ${sw.elapsedMilliseconds} ms');
  final kept = part.lengthSync();
  stdout.writeln('on disk after the cut: $kept bytes');

  sw = Stopwatch()..start();
  final done = await fetch(part);
  final ms = sw.elapsedMilliseconds;
  stdout.writeln('resumed to $done bytes in $ms ms '
      '(${(done - kept) / (ms / 1000) / 1e6} MB/s)');
  if (done != total) {
    stdout.writeln('SIZE MISMATCH: $done != $total');
    exit(1);
  }

  sw = Stopwatch()..start();
  final digest = (await sha256.bind(part.openRead()).first).toString();
  stdout.writeln('sha256 $digest in ${sw.elapsedMilliseconds} ms');
  if (digest != want) {
    stdout.writeln('CHECKSUM MISMATCH');
    exit(1);
  }

  sw = Stopwatch()..start();
  final input = InputFileStream(part.path);
  final archive = ZipDecoder().decodeStream(input);
  var files = 0;
  for (final e in archive) {
    if (!e.isFile) continue;
    final out = File('${dir.path}/out/${e.name}');
    out.parent.createSync(recursive: true);
    out.writeAsBytesSync(e.content as List<int>);
    files++;
  }
  await input.close();
  stdout.writeln('unpacked $files files in ${sw.elapsedMilliseconds} ms');
  final probe = File('${dir.path}/out/qcf/p604.ttf');
  stdout.writeln('p604.ttf present: ${probe.existsSync()} '
      '(${probe.existsSync() ? probe.lengthSync() : 0} bytes)');
  dir.deleteSync(recursive: true);
  stdout.writeln('PIPELINE OK');
}
