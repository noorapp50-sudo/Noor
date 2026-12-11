// The download's recovery paths, exercised against a real local HTTP server:
// a server that ignores Range, a connection that drops mid-download, and a
// complete part file left behind by an interrupted unzip. No network.
//
//   flutter test test/pack_recovery_test.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:noor_flutter/asset_packs.dart';

late Directory root;
late ServerSocket socketServer;
late String url;
var requests = 0;
var mode = 'normal'; // normal | ignore-range | drop-once
var dropped = false;

Future<List<int>> buildZip() async {
  final a = Archive();
  for (final name in ['p1.ttf', 'p604.ttf']) {
    final bytes = utf8.encode('page font bytes for $name');
    a.addFile(ArchiveFile(name, bytes.length, bytes));
  }
  return ZipEncoder().encode(a)!;
}

/// A raw socket server, so the drop case can cut the body short the way a
/// flaky connection does instead of being a clean close.
Future<void> startServer(List<int> body) async {
  socketServer = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  url = 'http://127.0.0.1:${socketServer.port}/pack.zip';
  socketServer.listen((sock) {
    final buf = <int>[];
    late StreamSubscription sub;
    sub = sock.listen((data) async {
      buf.addAll(data);
      final text = latin1.decode(buf, allowInvalid: true);
      if (!text.contains('\r\n\r\n')) return;
      await sub.cancel();
      requests++;
      final m = RegExp(r'Range: bytes=(\d+)-', caseSensitive: false)
          .firstMatch(text);
      final wantsRest = m != null && mode != 'ignore-range';
      final from = wantsRest ? int.parse(m.group(1)!) : 0;
      final head = StringBuffer()
        ..write(wantsRest
            ? 'HTTP/1.1 206 Partial Content\r\n'
            : 'HTTP/1.1 200 OK\r\n')
        ..write('Content-Type: application/zip\r\n')
        ..write('Content-Length: ${body.length - from}\r\n')
        ..write('Connection: close\r\n');
      if (wantsRest) {
        head.write(
            'Content-Range: bytes $from-${body.length - 1}/${body.length}\r\n');
      }
      head.write('\r\n');
      sock.add(latin1.encode(head.toString()));
      if (mode == 'drop-once' && !dropped && from == 0) {
        dropped = true;
        sock.add(body.sublist(0, body.length ~/ 2));
        await sock.flush();
        sock.destroy(); // a FIN in the middle of the body: a short read
        return;
      }
      sock.add(body.sublist(from));
      await sock.flush();
      sock.destroy();
    });
  });
}

Future<void> waitFor(PackState want, {int seconds = 25}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (DateTime.now().isBefore(end)) {
    if (AssetPacks.instance.stateOf('qcf') == want) return;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  fail('pack never reached $want, it is ${AssetPacks.instance.stateOf('qcf')}');
}

void main() {
  late List<int> zip;
  late String digest;

  setUpAll(() async {
    zip = await buildZip();
    digest = sha256.convert(zip).toString();
  });

  setUp(() async {
    root = Directory.systemTemp.createTempSync('packroot');
    requests = 0;
    dropped = false;
    mode = 'normal';
    AssetPacks.instance.debugReset();
  });

  tearDown(() async {
    AssetPacks.instance.debugReset();
    AssetPacks.debugPacks = null;
    AssetPacks.debugRoot = null;
    await socketServer.close();
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  void point(String m) {
    mode = m;
    AssetPacks.debugRoot = root;
    AssetPacks.debugPacks = [
      NoorPack('qcf', 'fonts', url, digest, zip.length),
    ];
  }

  test('a server that ignores Range does not corrupt the file', () async {
    await startServer(zip);
    point('ignore-range');
    final part = File('${root.path}/qcf.part');
    part.parent.createSync(recursive: true);
    part.writeAsBytesSync(zip.sublist(0, 100)); // a part from an earlier run
    AssetPacks.instance.init();
    await waitFor(PackState.ready);
    final out = File('${root.path}/qcf/p1.ttf');
    expect(out.existsSync(), isTrue);
    expect(out.readAsStringSync(), 'page font bytes for p1.ttf');
    expect(part.existsSync(), isFalse, reason: 'the part is removed once unpacked');
  });

  test('a dropped connection resumes and finishes, and Retry is inert meanwhile', () async {
    await startServer(zip);
    point('drop-once');
    AssetPacks.instance.init();
    await waitFor(PackState.failed);
    expect(AssetPacks.instance.retryPending, isTrue);
    final before = requests;
    await AssetPacks.instance.retry(); // a tap during the backoff
    expect(requests, before, reason: 'no second fetch while a run is in flight');
    await waitFor(PackState.ready);
    expect(requests, 2, reason: 'one dropped attempt, one resumed attempt');
    expect(File('${root.path}/qcf/p604.ttf').existsSync(), isTrue);
  });

  test('a complete part from an interrupted unzip is unpacked, not re-requested', () async {
    await startServer(zip);
    point('normal');
    final part = File('${root.path}/qcf.part');
    part.parent.createSync(recursive: true);
    part.writeAsBytesSync(zip);
    AssetPacks.instance.init();
    await waitFor(PackState.ready);
    expect(requests, 0, reason: 'the whole file was already on disk');
    expect(File('${root.path}/qcf/p604.ttf').readAsStringSync(),
        'page font bytes for p604.ttf');
  });

  test('a corrupt complete part is thrown away and fetched again', () async {
    await startServer(zip);
    point('normal');
    final part = File('${root.path}/qcf.part');
    part.parent.createSync(recursive: true);
    final bad = List<int>.from(zip);
    bad[bad.length ~/ 2] ^= 0xFF;
    part.writeAsBytesSync(bad);
    AssetPacks.instance.init();
    await waitFor(PackState.ready);
    expect(requests, 1, reason: 'the bad part was re-fetched from zero');
    expect(File('${root.path}/qcf/p1.ttf').readAsStringSync(),
        'page font bytes for p1.ttf');
  });
}
