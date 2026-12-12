/// The big assets that do not ship inside the APK: the 604 Mushaf page fonts
/// and the bundled audio. Only the fonts fetch on their own, because the
/// Mushaf cannot render without them; the audio is optional, the setup screen
/// says so, and it is fetched when the person asks for it, never at startup.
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

/// The packs that fetch themselves at startup. The fonts must: without them
/// there is no Mushaf to open. The audio must not: it is offered as optional
/// and 45 MB of it before anyone has played anything is not optional in fact.
const kAutoPacks = {'qcf'};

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
  bool _busy = false; // a run is in flight right now
  int _fetched = 0; // bytes pulled off the network since the app started
  bool _retryPending = false; // failed, waiting out the backoff before trying again

  /// Test hooks: serve the packs from a local server and a temp directory so
  /// the recovery paths can be exercised without the network.
  @visibleForTesting
  static List<NoorPack>? debugPacks;
  @visibleForTesting
  static Directory? debugRoot;

  List<NoorPack> get _packs => debugPacks ?? kPacks;

  /// Test hook: put the singleton back to its first-run state.
  @visibleForTesting
  void debugReset() {
    _state.clear();
    _have.clear();
    _speed = 0;
    _error = null;
    _running = false;
    _busy = false;
    _retryPending = false;
    _root = null;
    _fetched = 0;
  }

  /// True while a failed pack is waiting out its backoff. The gate hides its
  /// Retry button during that window: tapping it would start a second fetch
  /// writing the same part file.
  bool get retryPending => _retryPending;

  /// Bytes this app has actually pulled from the network since it started.
  /// Counted as they arrive, so it is what first launch really costs.
  int get bytesFetched => _fetched;

  /// True while a fetch is in flight.
  bool get busy => _busy;

  PackState stateOf(String id) => _state[id] ?? PackState.absent;
  int haveOf(String id) => _have[id] ?? 0;
  double get speed => _speed;
  String? get error => _error;
  bool get quranReady => stateOf('qcf') == PackState.ready;
  bool get audioReady => stateOf('audio') == PackState.ready;

  /// Bytes still to fetch across every pack the app is actually fetching: the
  /// ones it fetches by itself, and any other one the person has started.
  int get bytesLeft {
    var left = 0;
    for (final p in _packs) {
      final s = stateOf(p.id);
      if (s == PackState.ready) continue;
      if (s == PackState.absent && !kAutoPacks.contains(p.id)) continue;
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
    for (final p in _packs) {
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
    final forced = debugRoot;
    if (forced != null) {
      if (!forced.existsSync()) forced.createSync(recursive: true);
      return forced;
    }
    final r = _root ??= Directory(
        '${(await getApplicationSupportDirectory()).path}/packs');
    if (!r.existsSync()) r.createSync(recursive: true);
    return r;
  }

  /// Does the pack actually have what it promises on disk?
  bool _packFilesPresent(NoorPack p, Directory root) {
    final must = switch (p.id) {
      // Every page the mushaf can open needs its own face, so check the ones
      // that prove the unpack ran to the end rather than sampling a few.
      'qcf' => ['p1.ttf', 'p3.ttf', 'p604.ttf', 'sura_names.ttf'],
      // One file from each audio folder the app plays out of, so a pack that
      // is marked ready but has lost its contents is re-downloaded instead of
      // leaving every listen button silently hidden.
      'audio' => [
        'prophets/shuayb_02.ogg',
        'seerah/s30_01.ogg',
        'names/99.m4a',
        'duas/9_02.m4a',
      ],
      _ => <String>[],
    };
    for (final rel in must) {
      final f = File('${root.path}/${p.id}/$rel');
      if (!f.existsSync() || f.lengthSync() < 1024) return false;
    }
    return true;
  }

  /// Where a packed file lives on disk, or null when its pack is not installed.
  File? fileFor(String relative) {
    final root = debugRoot ?? _root;
    if (root == null) return null;
    final f = File('${root.path}/$relative');
    return f.existsSync() ? f : null;
  }

  /// Called once at startup. Reads the markers, then downloads the packs the
  /// app fetches by itself (the fonts) without blocking the caller.
  Future<void> init() async {
    if (_running) return;
    _running = true;
    final root = await _dir();
    for (final p in _packs) {
      _hoist(root, p);
      final marker = File('${root.path}/${p.id}/.ok');
      // The marker alone is not proof: a pack can be marked ok while the files
      // it promises are gone (an update that moved the directory, a cleaner
      // that took the contents, a partial copy). Trusting the marker is what
      // let the reader paint pages it had no font for.
      final ok = marker.existsSync() &&
          marker.readAsStringSync().trim() == p.sha256 &&
          _packFilesPresent(p, root);
      if (ok) {
        _state[p.id] = PackState.ready;
        _have[p.id] = p.bytes;
      } else {
        if (marker.existsSync()) {
          try {
            marker.deleteSync();
          } catch (_) {}
        }
        _state[p.id] = PackState.absent;
      }
    }
    notifyListeners();
    unawaited(_runAll());
  }

  Future<void> _runAll() async {
    if (_busy) return; // one run at a time: a second would share the part file
    _busy = true;
    try {
      for (final p in _packs) {
        if (!kAutoPacks.contains(p.id)) continue;
        if (_state[p.id] == PackState.ready) continue;
        await _fetch(p);
      }
    } finally {
      _busy = false;
    }
  }

  /// The pack with this id, or null.
  NoorPack? packOf(String id) {
    for (final p in _packs) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Fetch one pack now, from a button. Single-flight with the startup run.
  Future<void> ensurePack(String id) async {
    if (_busy) return;
    final p = packOf(id);
    if (p == null || stateOf(id) == PackState.ready) return;
    _busy = true;
    _retryPending = false;
    _error = null;
    notifyListeners();
    try {
      await _fetch(p);
    } finally {
      _busy = false;
    }
  }

  /// Retry button on the Quran gate. Ignored while a run is already in flight.
  Future<void> retry() async {
    if (_busy) return;
    _retryPending = false;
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
        _retryPending = false;
        notifyListeners();
        // A complete part is already the whole file: an interrupted unzip
        // leaves one behind. Checking it here beats asking the server for
        // bytes past its end, which some servers answer with 416.
        final complete = part.existsSync() && part.lengthSync() == p.bytes;
        if (!complete) await _downloadTo(p, part);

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
        _retryPending = attempt < 5;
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
      if (start >= p.bytes) {
        // A full-length part is verified and unpacked by _fetch; anything
        // longer is junk. Either way there is nothing to ask the server for.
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
      // A 200 to a Range request means the server ignored it and is sending the
      // whole file from the top. Appending that would splice a duplicate into
      // the middle of the part, so the file starts over instead.
      final restart = res.statusCode == 200 && start > 0;
      if (restart) {
        _have[p.id] = 0;
        _speed = 0;
      }
      final sink = part.openSync(mode: restart ? FileMode.write : FileMode.append);
      var got = restart ? 0 : start;
      var lastAt = DateTime.now();
      var lastBytes = got;
      await for (final chunk in res.stream) {
        sink.writeFromSync(chunk);
        got += chunk.length;
        _fetched += chunk.length;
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
    final files = archive.where((e) => e.isFile).toList();
    // Both packs are zipped with a folder of their own at the top
    // ('qcf/p1.ttf', 'audio/names/01.m4a'). Unpacked as-is that folder landed
    // inside the pack folder, so every lookup by the path the app uses
    // (packs/qcf/p3.ttf) missed the file that was sitting one level deeper,
    // and the reader fell back to the platform font. Drop that shared top
    // folder so the tree on disk is the one every caller expects.
    final root = _sharedTopFolder(files.map((e) => e.name));
    for (final entry in files) {
      var name = entry.name;
      if (name.contains('..') || name.startsWith('/')) continue;
      if (root != null && name.startsWith('$root/')) {
        name = name.substring(root.length + 1);
      }
      if (name.isEmpty) continue;
      final out = File('${dir.path}/$name');
      out.parent.createSync(recursive: true);
      out.writeAsBytesSync(entry.content as List<int>);
    }
    await input.close();
  }

  /// The single folder every entry sits under, or null when the archive has
  /// its files at the top already.
  static String? _sharedTopFolder(Iterable<String> names) {
    String? top;
    for (final n in names) {
      final i = n.indexOf('/');
      if (i <= 0) return null; // a file at the top: nothing to strip
      final head = n.substring(0, i);
      top ??= head;
      if (top != head) return null; // two top folders: nothing to strip
    }
    return top;
  }

  /// Installs written before the unpack was fixed have the archive's folder
  /// nested inside the pack folder (packs/qcf/qcf/p3.ttf). Move that tree up
  /// instead of downloading 52 MB again to repair the path.
  void _hoist(Directory root, NoorPack p) {
    final nested = Directory('${root.path}/${p.id}/${p.id}');
    if (!nested.existsSync()) return;
    try {
      for (final e in nested.listSync()) {
        final name = e.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
        final dest = '${root.path}/${p.id}/$name';
        if (FileSystemEntity.typeSync(dest) != FileSystemEntityType.notFound) {
          continue;
        }
        if (e is Directory) {
          e.renameSync(dest);
        } else if (e is File) {
          e.renameSync(dest);
        }
      }
      if (nested.listSync().isEmpty) nested.deleteSync();
    } catch (_) {
      // Anything that will not move is caught by the presence check below,
      // which re-downloads the pack.
    }
  }
}
