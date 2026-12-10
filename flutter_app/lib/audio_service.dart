import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'downloads.dart';
import 'quran_meta.dart';

/// App-global recitation audio — port of AudioContext.tsx. A single player
/// survives navigation so recitation keeps playing across sections, with the
/// mini player bar reflecting it everywhere (see mini_player.dart).
class NoorAudio extends ChangeNotifier {
  NoorAudio._() {
    _init();
  }
  static final NoorAudio instance = NoorAudio._();

  final AudioPlayer _player = AudioPlayer();

  String reciterId = '';
  String reciterName = '';
  String serverUrl = '';
  int? surahNum;
  String surahName = '';
  bool isPlaying = false;
  bool isLoading = false;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  bool autoPlay = true;
  /// True when the surah now playing came off the phone instead of the network.
  bool playingLocal = false;

  static const _media = MethodChannel('noor/media');
  bool _notifShown = false;

  void _syncNotif() {
    if (kIsWeb) return;
    try {
      if (surahNum == null) {
        if (_notifShown) _media.invokeMethod('hide');
        _notifShown = false;
        return;
      }
      _notifShown = true;
      final name = surahName.isNotEmpty ? surahName : 'سورة $surahNum';
      _media.invokeMethod('show', {
        'title': name,
        'sub': reciterName,
        'playing': isPlaying,
        'pos': position.inMilliseconds,
        'dur': duration.inMilliseconds,
      });
    } catch (_) {}
  }

  Future<void> _init() async {
    if (!kIsWeb) {
      _media.setMethodCallHandler((c) async {
        if (c.method == 'action') {
          final m = Map<String, dynamic>.from(c.arguments as Map);
          switch (m['a']) {
            case 'stop':
              await stop();
            case 'next':
              await seekNext();
            case 'prev':
              await seekPrev();
            case 'play':
              if (!isPlaying) await togglePlay();
            case 'pause':
              if (isPlaying) await pause();
            case 'seek':
              final ms = (m['v'] as num).toInt();
              if (duration.inMilliseconds > 0) {
                seekFraction(ms / duration.inMilliseconds);
              }
            default:
              await togglePlay();
          }
        }
      });
    }
    final prefs = await SharedPreferences.getInstance();
    autoPlay = prefs.getString('noor_autoplay') != 'false';
    _player.onPlayerStateChanged.listen((s) {
      isPlaying = s == PlayerState.playing;
      if (isPlaying) isLoading = false;
      _syncNotif();
      notifyListeners();
    });
    _player.onPositionChanged.listen((p) {
      position = p;
      notifyListeners();
    });
    _player.onDurationChanged.listen((d) {
      duration = d;
      _syncNotif();
      notifyListeners();
    });
    _player.onPlayerComplete.listen((_) {
      if (autoPlay && surahNum != null && surahNum! < 114) {
        play(
          reciterId: reciterId,
          reciterName: reciterName,
          serverUrl: serverUrl,
          surahNum: surahNum! + 1,
          surahName: '',
        );
      } else {
        isPlaying = false;
        position = Duration.zero;
        notifyListeners();
      }
    });
  }

  /// The source the player uses for a surah: the copy saved on the phone when
  /// there is one, otherwise the stream. Kept in one place so the offline
  /// promise is a single checkable decision rather than scattered branches.
  static Source sourceFor({
    required String reciterId,
    required String serverUrl,
    required int surahNum,
  }) {
    final local =
        NoorDownloads.instance.localPath(reciterId, serverUrl, surahNum);
    if (local != null) return DeviceFileSource(local);
    return UrlSource('$serverUrl${surahNum.toString().padLeft(3, '0')}.mp3');
  }

  Future<void> play({
    required String reciterId,
    required String reciterName,
    required String serverUrl,
    required int surahNum,
    required String surahName,
  }) async {
    this.reciterId = reciterId;
    this.reciterName = reciterName;
    this.serverUrl = serverUrl;
    this.surahNum = surahNum;
    this.surahName = surahName.isNotEmpty
        ? surahName
        : (surahNum >= 1 && surahNum <= 114
            ? kSurahs[surahNum - 1].name
            : 'سورة $surahNum');
    isLoading = true;
    position = Duration.zero;
    notifyListeners();
    final src = sourceFor(
        reciterId: reciterId, serverUrl: serverUrl, surahNum: surahNum);
    playingLocal = src is DeviceFileSource;
    try {
      await _player.play(src);
    } catch (_) {
      isLoading = false;
      isPlaying = false;
      notifyListeners();
    }
  }

  Future<void> togglePlay() async {
    if (isPlaying) {
      await _player.pause();
    } else if (surahNum != null) {
      await _player.resume();
    }
  }

  Future<void> pause() async {
    await _player.pause();
  }

  void seekFraction(double fraction) {
    if (duration.inMilliseconds == 0) return;
    _player.seek(Duration(
        milliseconds: (fraction * duration.inMilliseconds).round()));
  }

  Future<void> seekNext() async {
    final cur = surahNum;
    if (cur == null || cur >= 114) return;
    await play(
        reciterId: reciterId,
        reciterName: reciterName,
        serverUrl: serverUrl,
        surahNum: cur + 1,
        surahName: '');
  }

  Future<void> seekPrev() async {
    final cur = surahNum;
    if (cur == null || cur <= 1) return;
    await play(
        reciterId: reciterId,
        reciterName: reciterName,
        serverUrl: serverUrl,
        surahNum: cur - 1,
        surahName: '');
  }

  Future<void> stop() async {
    await _player.stop();
    surahNum = null;
    isPlaying = false;
    isLoading = false;
    position = Duration.zero;
    duration = Duration.zero;
    _syncNotif();
    notifyListeners();
  }

  /// Demo/screenshot helper: seed a fake playing state without audio.
  void seedDemo() {
    reciterId = '7';
    reciterName = 'مشاري راشد العفاسي';
    serverUrl = 'https://server8.mp3quran.net/afs/';
    surahNum = 18;
    surahName = 'الكهف';
    isPlaying = true;
    position = const Duration(minutes: 3, seconds: 42);
    duration = const Duration(minutes: 33, seconds: 10);
    notifyListeners();
  }

  Future<void> toggleAutoPlay() async {
    autoPlay = !autoPlay;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('noor_autoplay', '$autoPlay');
  }
}
