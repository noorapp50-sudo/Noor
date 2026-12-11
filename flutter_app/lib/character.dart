import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One source of truth for the character's face.
///
/// Every screen that shows the character asks this controller which face to
/// draw, and tells it what just happened. Nothing else chooses an asset, so a
/// face can never disagree with the body it sits on: the sprites are all on the
/// same canvas, so switching the expression never moves the body.
class CharacterController extends ChangeNotifier {
  CharacterController._();
  static final CharacterController instance = CharacterController._();

  static const _faces = <String, List<String>>{
    'male': [
      'face-1-happy',
      'face-2-laugh',
      'face-3-calm',
      'face-4-curious',
      'face-5-thinking',
      'face-6-surprised',
      'face-7-sad',
      'face-8-confident',
    ],
    'female': [
      'face-1-happy',
      'face-2-laugh',
      'face-3-calm',
      'face-4-curious',
      'face-5-thinking',
      'face-6-surprised',
      'face-7-sad',
      'face-8-confident',
    ],
  };

  String _gender = 'male';
  CharacterMood _mood = CharacterMood.calm;
  String? _message;

  String get gender => _gender;
  CharacterMood get mood => _mood;

  /// An optional line the character is saying. Screens that have one pass it in
  /// with the mood, so the face and the words always come from the same place.
  String? get message => _message;

  void setGender(String g) {
    final v = g == 'female' ? 'female' : 'male';
    if (v == _gender) return;
    _gender = v;
    notifyListeners();
  }

  /// What a screen reports: a right answer, a wrong one, or back to resting.
  void reactToAnswer(bool correct) => setMood(correct ? CharacterMood.laugh : CharacterMood.sad);

  /// One entry point for the whole app: a state picks the expression (and the
  /// optional line). Screens call this rather than choosing assets themselves.
  void show(CharacterMood m, {String? message}) {
    if (m == _mood && message == _message) return;
    _mood = m;
    _message = message;
    notifyListeners();
    _persistFace();
  }

  void setMood(CharacterMood m) => show(m);

  void rest() => show(CharacterMood.calm);

  /// The home-screen widget draws the same face, so the index goes to the
  /// preferences file the widget reads. Fire and forget: a slow write must
  /// never hold up a tap.
  Future<void> _persistFace() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt('noor_char_face', _mood.index);
    } catch (_) {}
  }

  /// A full-body pose for the welcome screen. The bodies are separate sprites
  /// from the faces, so only this one moves the whole figure.
  String get poseAsset {
    final folder = _gender == 'female' ? 'girl' : 'boy';
    final pose = switch (_mood) {
      CharacterMood.laugh => 'pose-cheer',
      CharacterMood.confident => 'pose-point',
      _ => 'pose-hello',
    };
    return 'assets/images/char/$folder/$pose.png';
  }

  String get faceAsset {
    final folder = _gender == 'female' ? 'girl' : 'boy';
    final name = _faces[_gender]![_mood.index.clamp(0, _faces[_gender]!.length - 1)];
    return 'assets/images/char/$folder/$name.png';
  }
}

/// The eight expressions the sprites carry, in the order the files use.
enum CharacterMood {
  happy,
  laugh,
  calm,
  curious,
  thinking,
  surprised,
  sad,
  confident,
}

/// The character's face, drawn from the controller so every caller stays in
/// step with the quiz or whatever else just happened.
class CharacterFace extends StatelessWidget {
  final double size;
  final CharacterController? controller;
  const CharacterFace({super.key, this.size = 96, this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller ?? CharacterController.instance;
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) => ClipOval(
        child: Image.asset(
          c.faceAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// The full figure, for the welcome screen and anywhere the whole character is
/// wanted. Same controller, same expression.
class CharacterBody extends StatelessWidget {
  final double height;
  final CharacterController? controller;
  const CharacterBody({super.key, this.height = 286, this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller ?? CharacterController.instance;
    return AnimatedBuilder(
      animation: c,
      builder: (_, __) => Image.asset(c.poseAsset, height: height, fit: BoxFit.contain),
    );
  }
}
