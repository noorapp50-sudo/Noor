// What the very first launch actually pulls off the network.
//
// The real init() is run against the real release URLs with an empty packs
// directory, and the bytes counted are the bytes the server sent. Not a sum of
// file sizes: it is the transfer, retries and resumes included.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:noor_flutter/asset_packs.dart';

Future<void> _settle() async {
  await Future<void>.delayed(const Duration(milliseconds: 300));
  final sw = Stopwatch()..start();
  while (AssetPacks.instance.busy) {
    await Future<void>.delayed(const Duration(seconds: 2));
    // ignore: avoid_print
    print('  t=${sw.elapsed.inSeconds}s bytes=${AssetPacks.instance.bytesFetched} '
        'qcf=${AssetPacks.instance.stateOf('qcf')} audio=${AssetPacks.instance.stateOf('audio')}');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('first launch byte count', () async {
    // flutter_test installs a stub HttpClient that answers every request with
    // 400; this test is about real bytes over the real wire.
    HttpOverrides.global = null;
    final root = Directory.systemTemp.createTempSync('noor-packs-');
    AssetPacks.debugRoot = root;
    final packs = AssetPacks.instance..debugReset();
    final sw = Stopwatch()..start();
    await packs.init();
    await _settle();
    final launch = packs.bytesFetched;
    // ignore: avoid_print
    print('FIRST LAUNCH: $launch bytes in ${sw.elapsed.inSeconds}s '
        '(qcf=${packs.stateOf('qcf')}, audio=${packs.stateOf('audio')})');

    // Now ask for the audio the way a person would, from the control that
    // offers it, and count again.
    await packs.ensurePack('audio');
    await _settle();
    // ignore: avoid_print
    print('AFTER ASKING FOR AUDIO: ${packs.bytesFetched - launch} more bytes '
        '(total ${packs.bytesFetched}, audio=${packs.stateOf('audio')})');
    expect(packs.stateOf('qcf'), PackState.ready);
    expect(packs.stateOf('audio'), PackState.ready);
    AssetPacks.debugRoot = null;
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  }, timeout: const Timeout(Duration(minutes: 20)));
}
