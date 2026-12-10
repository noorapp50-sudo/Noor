import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'download_bridge.dart';

/// One surah kept on the phone.
class NoorDownload {
  final String key;
  final String reciterId, reciterName, serverUrl, surahName, path;
  final int surahNum, bytes, addedAt;
  const NoorDownload({
    required this.key,
    required this.reciterId,
    required this.reciterName,
    required this.serverUrl,
    required this.surahName,
    required this.path,
    required this.surahNum,
    required this.bytes,
    this.addedAt = 0,
  });

  Map<String, dynamic> toJson() => {
        'key': key,
        'reciterId': reciterId,
        'reciterName': reciterName,
        'serverUrl': serverUrl,
        'surahName': surahName,
        'path': path,
        'surahNum': surahNum,
        'bytes': bytes,
        'addedAt': addedAt,
      };

  factory NoorDownload.fromJson(Map<String, dynamic> j) => NoorDownload(
        key: j['key'] as String,
        reciterId: j['reciterId'] as String,
        reciterName: j['reciterName'] as String,
        serverUrl: j['serverUrl'] as String,
        surahName: j['surahName'] as String,
        path: j['path'] as String,
        surahNum: (j['surahNum'] as num).toInt(),
        bytes: (j['bytes'] as num?)?.toInt() ?? 0,
        addedAt: (j['addedAt'] as num?)?.toInt() ?? 0,
      );
}

/// Surahs kept for offline listening.
///
/// Files live in the app's private support directory, which no other app and
/// no phone music player can see, and they are played from there by the same
/// player that streams — nothing is written to a shared folder and nothing is
/// handed to another app. The index is a small JSON map in SharedPreferences
/// so the downloaded list survives a restart; every entry is checked against
/// the file on disk when it loads.
class NoorDownloads extends ChangeNotifier {
  NoorDownloads._();
  static final NoorDownloads instance = NoorDownloads._();

  static const _kIndex = 'noor_dl_index';

  final Map<String, NoorDownload> items = {};
  final Map<String, double> progress = {};
  final Map<String, String> errors = {};

  bool loaded = false;
  Directory? _dir;

  /// Tests run without the storage plugin, so they point the folder at a temp
  /// directory. Nothing in the app sets this.
  @visibleForTesting
  static Directory? dirOverride;

  /// Stable key for one surah of one reciter's moshaf. The server URL is part
  /// of the hash because a reciter can carry several moshafs, and the same
  /// surah from murattal and mujawwad must not overwrite each other.
  static String keyFor(String reciterId, String serverUrl, int surahNum) =>
      'r${reciterId}_${_hash(serverUrl)}_s$surahNum';

  static int _hash(String s) {
    var h = 7;
    for (final c in s.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h;
  }

  static String fileName(String reciterId, String serverUrl, int surahNum) =>
      '${keyFor(reciterId, serverUrl, surahNum)}.mp3';

  Future<Directory> _ensureDir() async {
    if (_dir != null) return _dir!;
    final base = dirOverride ?? await getApplicationSupportDirectory();
    final d = Directory('${base.path}/recitations');
    if (!await d.exists()) await d.create(recursive: true);
    _dir = d;
    return d;
  }

  /// Reads the index and drops anything whose file is gone, so a cleared app
  /// folder cannot leave the list claiming a surah is on the phone.
  Future<void> load() async {
    if (loaded) return;
    loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kIndex);
      if (raw == null) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      var changed = false;
      for (final e in map.entries) {
        try {
          final d = NoorDownload.fromJson((e.value as Map).cast<String, dynamic>());
          if (await File(d.path).exists()) {
            items[e.key] = d;
          } else {
            changed = true;
          }
        } catch (_) {
          changed = true;
        }
      }
      if (changed) await _save();
    } catch (_) {
      // No storage plugin (widget tests) or unreadable index: start empty.
    }
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _kIndex, jsonEncode(items.map((k, v) => MapEntry(k, v.toJson()))));
    } catch (_) {}
  }

  bool isDownloading(String key) => progress.containsKey(key);

  NoorDownload? get(String reciterId, String serverUrl, int surahNum) =>
      items[keyFor(reciterId, serverUrl, surahNum)];

  /// Local file for this surah, or null when it is not on the phone.
  String? localPath(String reciterId, String serverUrl, int surahNum) =>
      get(reciterId, serverUrl, surahNum)?.path;

  int get totalBytes =>
      items.values.fold(0, (sum, d) => sum + d.bytes);

  /// Downloaded surahs, newest first.
  List<NoorDownload> get list {
    final l = items.values.toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return l;
  }

  /// One at a time, in the order they were asked for: a phone on a slow line
  /// would otherwise split its bandwidth across several files and finish none
  /// of them. The returned future completes when that surah is done or has
  /// failed, so the caller's toast still means what it says.
  final List<_DlReq> _queue = [];
  bool _busy = false;

  Future<void> download({
    required String reciterId,
    required String reciterName,
    required String serverUrl,
    required int surahNum,
    required String surahName,
  }) {
    final key = keyFor(reciterId, serverUrl, surahNum);
    if (items.containsKey(key) || progress.containsKey(key)) {
      return Future<void>.value();
    }
    if (_queue.any((r) => r.key == key)) return Future<void>.value();
    final req =
        _DlReq(key, reciterId, reciterName, serverUrl, surahNum, surahName);
    _queue.add(req);
    // The row shows its ring the moment the tap lands, even while it waits.
    progress[key] = 0;
    notifyListeners();
    unawaited(_pump());
    return req.done.future;
  }

  Future<void> _pump() async {
    if (_busy) return;
    _busy = true;
    try {
      while (_queue.isNotEmpty) {
        final r = _queue.removeAt(0);
        try {
          await _run(r);
        } catch (_) {}
        if (!r.done.isCompleted) r.done.complete();
      }
    } finally {
      _busy = false;
      await DownloadBridge.stop();
    }
  }

  Future<void> _run(_DlReq r) async {
    final key = r.key;
    final reciterId = r.reciterId;
    final reciterName = r.reciterName;
    final serverUrl = r.serverUrl;
    final surahNum = r.surahNum;
    final surahName = r.surahName;
    final url = '$serverUrl${surahNum.toString().padLeft(3, '0')}.mp3';
    progress[key] = 0;
    errors.remove(key);
    notifyListeners();

    File? part;
    try {
      final dir = await _ensureDir();
      final out = File('${dir.path}/${fileName(reciterId, serverUrl, surahNum)}');
      part = File('${out.path}.part');
      final req = http.Request('GET', Uri.parse(url));
      final resp = await http.Client().send(req);
      if (resp.statusCode != 200) throw Exception('HTTP ${resp.statusCode}');
      final total = resp.contentLength ?? 0;
      final sink = part.openWrite();
      var received = 0;
      var lastPaint = 0;
      // Ask Android to hold the process up for as long as this file takes, so
      // the download survives the user switching apps.
      await DownloadBridge.start('جارٍ تحميل التلاوات', '$surahName — $reciterName');
      await for (final chunk in resp.stream) {
        sink.add(chunk);
        received += chunk.length;
        // Repaint at most every 4% so a fast file does not flood the frame.
        final pct = total > 0 ? (received / total) * 100 : 0.0;
        if (pct - lastPaint >= 4) {
          lastPaint = pct.round();
          final frac = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
          progress[key] = frac;
          notifyListeners();
          await DownloadBridge.update('جارٍ تحميل التلاوات',
              '$surahName — $reciterName', (frac * 100).round());
        }
      }
      await sink.flush();
      await sink.close();
      if (part.existsSync()) await part.rename(out.path);
      progress[key] = 1;
      items[key] = NoorDownload(
        key: key,
        reciterId: reciterId,
        reciterName: reciterName,
        serverUrl: serverUrl,
        surahName: surahName,
        path: out.path,
        surahNum: surahNum,
        bytes: received,
        addedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await _save();
    } catch (_) {
      errors[key] = 'تعذّر التحميل';
      try {
        if (part != null && part.existsSync()) await part.delete();
      } catch (_) {}
    } finally {
      progress.remove(key);
      await DownloadBridge.stop();
      notifyListeners();
    }
  }

  Future<void> delete(String key) async {
    final d = items.remove(key);
    notifyListeners();
    await _save();
    if (d == null) return;
    try {
      final f = File(d.path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  /// Test hook: start from a clean slate between checks.
  @visibleForTesting
  void resetForTest() {
    items.clear();
    progress.clear();
    errors.clear();
    _queue.clear();
    _busy = false;
    loaded = false;
    _dir = null;
  }

  /// Test/demo hook: drive the progress ring without touching the network.
  @visibleForTesting
  void setProgressForTest(String key, double? pct) {
    if (pct == null) {
      progress.remove(key);
    } else {
      progress[key] = pct;
    }
    notifyListeners();
  }

  /// Test/demo hook: record an entry without touching the network.
  @visibleForTesting
  void seed(List<NoorDownload> list) {
    for (final d in list) {
      items[d.key] = d;
    }
    loaded = true;
    notifyListeners();
  }
}

/// One queued surah, and the future its caller is waiting on.
class _DlReq {
  final String key, reciterId, reciterName, serverUrl, surahName;
  final int surahNum;
  final Completer<void> done = Completer<void>();
  _DlReq(this.key, this.reciterId, this.reciterName, this.serverUrl,
      this.surahNum, this.surahName);
}
