import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noor_flutter/audio_service.dart';
import 'package:noor_flutter/downloads.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Live checks for the offline surah feature: a real surah is pulled from the
/// real server through the app's own download code, and the player is handed
/// that file instead of the stream.
const _afs = 'https://server8.mp3quran.net/afs/';

void main() {
  // No widget binding on purpose: it replaces HttpClient with a stub that
  // answers 400, and this suite needs the real server.
  late Directory tmp;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('noor_dl_');
    NoorDownloads.dirOverride = tmp;
    NoorDownloads.instance.resetForTest();
  });
  tearDown(() {
    NoorDownloads.dirOverride = null;
    NoorDownloads.instance.resetForTest();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('a real surah downloads into the app folder and plays from that file',
      () async {
    final dl = NoorDownloads.instance;
    await dl.load();
    expect(dl.get('7', _afs, 112), isNull,
        reason: 'nothing saved before the download');

    await dl.download(
        reciterId: '7',
        reciterName: 'مشاري راشد العفاسي',
        serverUrl: _afs,
        surahNum: 112,
        surahName: 'الإخلاص');

    final item = dl.get('7', _afs, 112);
    expect(item, isNotNull, reason: 'index entry written');
    final f = File(item!.path);
    expect(f.existsSync(), isTrue, reason: 'file on disk');
    expect(f.path, startsWith(tmp.path), reason: 'inside the app folder only');
    final len = f.lengthSync();
    expect(len, greaterThan(100000), reason: 'a real audio payload');
    expect(item.bytes, len, reason: 'recorded size matches the file');
    expect(dl.progress.containsKey(item.key), isFalse,
        reason: 'progress cleared when it finished');
    expect(dl.totalBytes, len);
    // ignore: avoid_print
    print('downloaded $len bytes -> ${f.path}');

    // The player is handed the saved file, not the URL.
    final src =
        NoorAudio.sourceFor(reciterId: '7', serverUrl: _afs, surahNum: 112);
    expect(src, isA<DeviceFileSource>());
    expect((src as DeviceFileSource).path, f.path);

    // Anything not saved still streams.
    final stream =
        NoorAudio.sourceFor(reciterId: '7', serverUrl: _afs, surahNum: 113);
    expect(stream, isA<UrlSource>());
    expect((stream as UrlSource).url, '${_afs}113.mp3');

    // Delete takes the file with it and the player goes back to the stream.
    await dl.delete(item.key);
    expect(f.existsSync(), isFalse);
    expect(dl.get('7', _afs, 112), isNull);
    expect(NoorAudio.sourceFor(reciterId: '7', serverUrl: _afs, surahNum: 112),
        isA<UrlSource>());
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('the index drops entries whose file is gone', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = Directory('${tmp.path}/recitations')
      ..createSync(recursive: true);
    final kept = File('${dir.path}/kept.mp3')
      ..writeAsBytesSync(List<int>.filled(4096, 7));
    final keptKey = NoorDownloads.keyFor('7', _afs, 36);
    final goneKey = NoorDownloads.keyFor('7', _afs, 18);
    SharedPreferences.setMockInitialValues({
      'noor_dl_index': jsonEncode({
        keptKey: {
          'key': keptKey,
          'reciterId': '7',
          'reciterName': 'مشاري راشد العفاسي',
          'serverUrl': _afs,
          'surahName': 'يس',
          'path': kept.path,
          'surahNum': 36,
          'bytes': 4096,
          'addedAt': 2,
        },
        goneKey: {
          'key': goneKey,
          'reciterId': '7',
          'reciterName': 'مشاري راشد العفاسي',
          'serverUrl': _afs,
          'surahName': 'الكهف',
          'path': '${dir.path}/missing.mp3',
          'surahNum': 18,
          'bytes': 9000,
          'addedAt': 1,
        },
      }),
    });
    final dl = NoorDownloads.instance;
    await dl.load();
    expect(dl.get('7', _afs, 36), isNotNull, reason: 'file still there');
    expect(dl.get('7', _afs, 18), isNull, reason: 'file gone, entry dropped');
  });
}
