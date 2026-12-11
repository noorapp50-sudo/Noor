/// The big assets that do not ship inside the APK: the 604 Mushaf page fonts
/// and the bundled audio. They download once, in the background, on first open.
///
/// Nothing here is visible to the person using the app: no banner, no dialog.
/// The only surface is the Quran gate, which appears when the fonts are not
/// there yet and says exactly how many minutes are left.
import 'dart:async';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One downloadable pack. [sha256] is the whole file's digest, checked before
/// anything is unpacked; [bytes] is the exact size the server serves, which is
/// what the minute estimate is computed from.
class NoorPack {
  final String id;
  final String label;
  final String url;
  final String sha256;
  final int bytes;
  const NoorPack(this.id, this.label, this.url, this.sha256, this.bytes);
}

const _base = 'https://github.com/noorapp50-sudo/noor-builds/releases/download/assets-v1';

const kPacks = <NoorPack>[
  NoorPack(
    'qcf',
    'خطوط المصحف',
    '$_base/noor-qcf-fonts-v1.zip',
    '0984041824ab8df01c30e511b122f2d0bb3e3acf50fb5d282848de3e27ba1e28',
    52930433,
  ),
  NoorPack(
    'audio',
    'الصوتيات',
    '$_base/noor-audio-v1.zip',
    'dbff6f354403cca52c4637aec50d90e266b3b7fdd42771b39cb58ae899862c6a',
    45654299,
  ),
];

enum PackState { absent, downloading, verifying, unpacking, ready, failed }

class AssetPacks extends ChangeNotifier {
  AssetPacks._();
  static final AssetPacks instance = AssetPacks._();

  final Map<String, PackState> _state = {};
  final Map<String, int> _have = {};
  double _speed = 0; // bytes per second, smoothed
  String? _error;
  bool _running = false;
  Directory? _root;

  PackState stateOf(String id) => _state[id] ?? PackState.absent;
  int haveOf(String id) => _have[id] ?? 0;
  double get speed => _speed;
  String? get error => _error;
  bool get quranReady => stateOf('qcf') == PackState.ready;
  bool get audioReady => stateOf('audio') == PackState.ready;

  /// Bytes still to fetch across every pack that is not ready yet.
  int get bytesLeft {
    var left = 0;
    for (final p in kPacks) {
      if (stateOf(p.id) == PackState.ready) continue;
      left += (p.bytes - haveOf(p.id)).clamp(0, p.bytes);
    }
    return left;
  }

  /// Whole minutes left for one pack, counted from that pack's own remaining
  /// bytes and the speed actually measured. The packs download one after the
  /// other, so the Quran gate must not add the audio's bytes to the fonts'
  /// wait. Null while there is no speed to divide by yet.
  int? minutesLeftOf(String id) {
    NoorPack? pack;
    for (final p in kPacks) {
      if (p.id == id) pack = p;
    }
    if (pack == null) return null;
    if (stateOf(id) == PackState.ready) return 0;
    final left = (pack.bytes - haveOf(id)).clamp(0, pack.bytes);
    if (left <= 0) return 0;
    final s = _speed;
    if (s < 1024) return null;
    final mins = (left / s / 60).ceil();
    return mins < 1 ? 1 : mins;
  }

  /// Test hook: put the gate in a downloading state without a network, so a
  /// render can show the real sentence and a real number.
  @visibleForTesting
  void debugSeed({PackState? state, int? have, double? speed}) {
    if (state != null) _state['qcf'] = state;
    if (have != null) _have['qcf'] = have;
    if (speed != null) _speed = speed;
    notifyListeners();
  }

  /// Whole minutes left, from the bytes that are actually left and the speed
  /// actually measured. Null while there is no speed to divide by yet.
  int? get minutesLeft {
    final left = bytesLeft;
    if (left <= 0) return 0;
    final s = _speed;
    if (s < 1024) return null;
    final mins = (left / s / 60).ceil();
    return mins < 1 ? 1 : mins;
  }

  Future<Directory> _dir() async {
    final r = _root ??= Directory(
        '${(await getApplicationSupportDirectory()).path}/packs');
    if (!r.existsSync()) r.createSync(recursive: true);
    return r;
  }

  /// Where a packed file lives on disk, or null when its pack is not installed.
  File? fileFor(String relative) {
    final root = _root;
    if (root == null) return null;
    final f = File('${root.path}/$relative');
    return f.existsSync() ? f : null;
  }

  /// Called once at startup. Reads the markers, then downloads whatever is
  /// missing without blocking the caller.
  Future<void> init() async {
    if (_running) return;
    _running = true;
    final root = await _dir();
    for (final p in kPacks) {
      final marker = File('${root.path}/${p.id}/.ok');
      if (marker.existsSync() && marker.readAsStringSync().trim() == p.sha256) {
        _state[p.id] = PackState.ready;
        _have[p.id] = p.bytes;
      } else {
        _state[p.id] = PackState.absent;
      }
    }
    notifyListeners();
    unawaited(_runAll());
  }

  Future<void> _runAll() async {
    for (final p in kPacks) {
      if (_state[p.id] == PackState.ready) continue;
      await _fetch(p);
    }
  }

  /// Retry button on the Quran gate.
  Future<void> retry() async {
    _error = null;
    notifyListeners();
    await _runAll();
  }

  Future<void> _fetch(NoorPack p) async {
    final root = await _dir();
    final dir = Directory('${root.path}/${p.id}');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final part = File('${root.path}/${p.id}.part');

    var attempt = 0;
    while (attempt < 5) {
      attempt++;
      try {
        _state[p.id] = PackState.downloading;
        _error = null;
        notifyListeners();
        await _downloadTo(p, part);

        _state[p.id] = PackState.verifying;
        notifyListeners();
        final digest = await _sha256Of(part);
        if (digest != p.sha256) {
          part.deleteSync();
          throw StateError('checksum mismatch for ${p.id}');
        }

        _state[p.id] = PackState.unpacking;
        notifyListeners();
        await _unzip(part, dir);
        File('${dir.path}/.ok').writeAsStringSync(p.sha256);
        part.deleteSync();
        _state[p.id] = PackState.ready;
        _have[p.id] = p.bytes;
        notifyListeners();
        return;
      } catch (e) {
        _error = '$e';
        _state[p.id] = PackState.failed;
        notifyListeners();
        if (attempt >= 5) return;
        await Future<void>.delayed(Duration(seconds: 2 << attempt)); // 4,8,16,32
      }
    }
  }

  /// Resumable: asks for the rest of the file from whatever is already on disk.
  Future<void> _downloadTo(NoorPack p, File part) async {
    final client = http.Client();
    try {
      var start = part.existsSync() ? part.lengthSync() : 0;
      if (start > p.bytes) {
        part.deleteSync();
        start = 0;
      }
      _have[p.id] = start;
      final req = http.Request('GET', Uri.parse(p.url));
      if (start > 0) req.headers['Range'] = 'bytes=$start-';
      final res = await client.send(req);
      if (res.statusCode != 200 && res.statusCode != 206) {
        throw HttpException('HTTP ${res.statusCode}');
      }
      final sink = part.openSync(mode: FileMode.append);
      var got = start;
      var lastAt = DateTime.now();
      var lastBytes = got;
      await for (final chunk in res.stream) {
        sink.writeFromSync(chunk);
        got += chunk.length;
        _have[p.id] = got;
        final now = DateTime.now();
        final ms = now.difference(lastAt).inMilliseconds;
        if (ms >= 500) {
          final inst = (got - lastBytes) / (ms / 1000);
          _speed = _speed == 0 ? inst : (_speed * 0.7 + inst * 0.3);
          lastAt = now;
          lastBytes = got;
          notifyListeners();
        }
      }
      sink.closeSync();
      if (got < p.bytes) throw StateError('short read ${got}/${p.bytes}');
    } finally {
      client.close();
    }
  }

  Future<String> _sha256Of(File f) async {
    final out = await sha256.bind(f.openRead()).first;
    return out.toString();
  }

  Future<void> _unzip(File zipFile, Directory dir) async {
    final input = InputFileStream(zipFile.path);
    final archive = ZipDecoder().decodeStream(input);
    for (final entry in archive) {
      if (!entry.isFile) continue;
      final name = entry.name;
      if (name.contains('..') || name.startsWith('/')) continue;
      final out = File('${dir.path}/$name');
      out.parent.createSync(recursive: true);
      out.writeAsBytesSync(entry.content as List<int>);
    }
    await input.close();
  }
}
