import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every state the character has an answer for, from the design's expression
/// map. Screens name a state; they never choose an asset themselves.
enum CharacterState {
  welcome,
  nameField,
  nameEmpty,
  nameDigits,
  pickCompanion,
  registerDone,
  govIntro,
  govConfirmed,
  govNoResult,
  quizStart,
  quizRight,
  quizWrong,
  quizWrongAgain,
  quizScoring,
  quizGood,
  quizPoor,
  tasbihOpen,
  tasbih33,
  tasbih100,
  tasbihReset,
  azkarDone,
  quranFirst,
  qiblaCalibrate,
  adhanTime,
  loadingSlow,
  netError,
  emptyScreen,
  streak,
}

/// One line of the map: the face, the pose and what the character says.
class CharacterLook {
  final String face;
  final String pose;
  final String text;
  const CharacterLook(this.face, this.pose, this.text);
}

/// The single source of truth for the character's expression, pose and line.
///
/// The design's map lives here and nowhere else: a screen reports a state, this
/// picks the look, and a temporary state (a right or wrong answer) drops back to
/// the resting look after two seconds.
class CharacterController extends ChangeNotifier {
  CharacterController._();
  static final CharacterController instance = CharacterController._();

  static const restingFace = 'face-3-calm';
  static const restingPose = 'pose-hello';

  /// Four assets the character batch has not delivered yet: face-9-encourage,
  /// face-10-disappointed, pose-approve and pose-clap. Until they arrive these
  /// names resolve to the nearest face the app actually carries, so nothing
  /// draws an empty box. Deleting the entry is all it takes to use the real
  /// file the moment it lands.
  static const _standIn = <String, String>{
    'face-9-encourage': 'face-8-confident',
    'face-10-disappointed': 'face-7-sad',
    'pose-approve': 'pose-hello',
    'pose-clap': 'pose-cheer',
  };

  /// The map, exactly as the design lists it: 28 states, default calm.
  static const Map<CharacterState, CharacterLook> map = {
    CharacterState.welcome: CharacterLook(
        'face-1-happy', 'pose-hello', 'أهلًا بيك في نور! خلّينا نتعرّف عليك.'),
    CharacterState.nameField: CharacterLook(
        'face-3-calm', 'pose-point', 'اكتب اسمك هنا، ده اللي هيظهر في التطبيق.'),
    CharacterState.nameEmpty: CharacterLook(
        'face-4-curious', 'pose-point', 'لسه محتاج اسمك عشان نكمّل.'),
    CharacterState.nameDigits: CharacterLook(
        'face-5-thinking', 'pose-point', 'الاسم بالحروف بس، من غير أرقام أو رموز.'),
    CharacterState.pickCompanion: CharacterLook(
        'face-4-curious', 'pose-point', 'اختار الولد ولا البنت، واللي تختاره يفضل معاك.'),
    CharacterState.registerDone: CharacterLook(
        'face-2-laugh', 'pose-cheer', 'تمام! خلّينا نبدأ أول خطوة.'),
    CharacterState.govIntro: CharacterLook('face-3-calm', 'pose-point',
        'اختار محافظتك عشان نظبط مواعيد الصلاة والأذان على توقيتك.'),
    CharacterState.govConfirmed: CharacterLook(
        'face-1-happy', 'pose-approve', 'تمام، اتظبطت على توقيت محافظتك.'),
    CharacterState.govNoResult: CharacterLook(
        'face-6-surprised', 'pose-point', 'مفيش محافظة بالاسم ده، جرّب اسم تاني.'),
    CharacterState.quizStart: CharacterLook(
        'face-8-confident', 'pose-hello', 'يلا نجرّب سوا، الأسئلة سهلة.'),
    CharacterState.quizRight:
        CharacterLook('face-2-laugh', 'pose-cheer', 'صح! كده تمام.'),
    CharacterState.quizWrong:
        CharacterLook('face-7-sad', 'pose-point', 'قريب… حاول تاني.'),
    CharacterState.quizWrongAgain: CharacterLook(
        'face-9-encourage', 'pose-clap', 'متزعلش، المحاولة الجاية أحسن.'),
    CharacterState.quizScoring: CharacterLook(
        'face-5-thinking', 'pose-point', 'ثانية واحدة، بنحسب نتيجتك.'),
    CharacterState.quizGood: CharacterLook(
        'face-2-laugh', 'pose-cheer', 'ما شاء الله! نتيجة حلوة.'),
    CharacterState.quizPoor: CharacterLook(
        'face-10-disappointed', 'pose-hello', 'معلش، راجع وارجع تاني وأنا معاك.'),
    CharacterState.tasbihOpen:
        CharacterLook('face-3-calm', 'pose-hello', 'ابدأ التسبيح، كل عدّة بحسنة.'),
    CharacterState.tasbih33:
        CharacterLook('face-1-happy', 'pose-point', '٣٣، تمام كده.'),
    CharacterState.tasbih100:
        CharacterLook('face-2-laugh', 'pose-cheer', '١٠٠! ربنا يبارك فيك.'),
    CharacterState.tasbihReset:
        CharacterLook('face-3-calm', 'pose-point', 'ابتدينا من جديد.'),
    CharacterState.azkarDone: CharacterLook(
        'face-1-happy', 'pose-cheer', 'خلصت ورد النهاردة، تقبّل الله.'),
    CharacterState.quranFirst: CharacterLook(
        'face-8-confident', 'pose-point', 'اسحب الصفحة زي المصحف بالظبط.'),
    CharacterState.qiblaCalibrate: CharacterLook('face-4-curious', 'pose-point',
        'حرّك التليفون في الهوا كده عشان نظبط القبلة.'),
    CharacterState.adhanTime:
        CharacterLook('face-3-calm', 'pose-hello', 'حان وقت الصلاة، الله أكبر.'),
    CharacterState.loadingSlow:
        CharacterLook('face-5-thinking', 'pose-point', 'ثانية واحدة…'),
    CharacterState.netError:
        CharacterLook('face-7-sad', 'pose-hello', 'النت فصل، جرّب تاني.'),
    CharacterState.emptyScreen:
        CharacterLook('face-6-surprised', 'pose-point', 'مفيش حاجة هنا لسه.'),
    CharacterState.streak:
        CharacterLook('face-2-laugh', 'pose-cheer', '٧ أيام على التوالي! كمّل.'),
  };

  /// States whose look is a reaction: two seconds, then back to resting.
  static const _temporary = <CharacterState>{
    CharacterState.quizRight,
    CharacterState.quizWrong,
    CharacterState.quizWrongAgain,
    CharacterState.quizGood,
    CharacterState.quizPoor,
    CharacterState.govConfirmed,
    CharacterState.govNoResult,
    CharacterState.tasbih33,
    CharacterState.tasbih100,
    CharacterState.tasbihReset,
    CharacterState.azkarDone,
    CharacterState.registerDone,
    CharacterState.streak,
  };

  static const holdFor = Duration(seconds: 2);

  String _gender = 'male';
  CharacterState? _state;
  Timer? _revert;

  String get gender => _gender;

  CharacterLook get look =>
      _state == null ? const CharacterLook(restingFace, restingPose, '') : map[_state]!;

  String? get message => _state == null ? null : map[_state]!.text;

  void setGender(String g) {
    final v = g == 'female' ? 'female' : 'male';
    if (v == _gender) return;
    _gender = v;
    notifyListeners();
  }

  /// What every screen calls. A reaction state shows for two seconds and then
  /// drops back to the resting look, so the character never stays stuck on an
  /// old answer.
  void show(CharacterState s) {
    _revert?.cancel();
    _state = s;
    notifyListeners();
    _persistFace();
    if (_temporary.contains(s)) {
      _revert = Timer(holdFor, () {
        _state = null;
        notifyListeners();
        _persistFace();
      });
    }
  }

  void rest() {
    _revert?.cancel();
    if (_state == null) return;
    _state = null;
    notifyListeners();
    _persistFace();
  }

  /// Convenience for the quiz screens, which only know right from wrong.
  void reactToAnswer(bool correct) =>
      show(correct ? CharacterState.quizRight : CharacterState.quizWrong);

  String get _folder => _gender == 'female' ? 'girl' : 'boy';

  static String _resolved(String name) => _standIn[name] ?? name;

  String get faceAsset => 'assets/images/char/$_folder/${_resolved(look.face)}.png';

  String get poseAsset => 'assets/images/char/$_folder/${_resolved(look.pose)}.png';

  /// The home-screen widget draws the same face, so the index goes to the
  /// preferences file the widget reads. Fire and forget: a slow write must
  /// never hold up a tap.
  Future<void> _persistFace() async {
    try {
      const order = [
        'face-1-happy',
        'face-2-laugh',
        'face-3-calm',
        'face-4-curious',
        'face-5-thinking',
        'face-6-surprised',
        'face-7-sad',
        'face-8-confident',
      ];
      final i = order.indexOf(_resolved(look.face));
      final p = await SharedPreferences.getInstance();
      await p.setInt('noor_char_face', i < 0 ? 2 : i);
    } catch (_) {}
  }
}

/// The character's face, drawn from the controller so every caller stays in
/// step with whatever just happened.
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
        child: Image.asset(c.faceAsset, width: size, height: size, fit: BoxFit.cover),
      ),
    );
  }
}

/// The whole figure, for the welcome screen and anywhere the body is wanted.
/// Same controller, same expression.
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
