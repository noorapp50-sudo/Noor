import 'theme.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'state.dart';
import 'character.dart';
import 'character_coach.dart';
import 'package:geolocator/geolocator.dart';

final _ink = NoorColors.panel2;
final _brown = NoorColors.border;

// The welcome screen's own palette, from Seif's design: brown, two creams,
// ink and gold. Kept local so the rest of the app's theme is untouched.
const _cBrown = Color(0xFF6B482B);
const _cCream1 = Color(0xFFFBF1DF);
const _cCream2 = Color(0xFFFBF5EA);
const _cInk2 = Color(0xFF33241A);
const _cMuted = Color(0x996B482B);

/// Onboarding: step 1 name + gender, step 2 governorate.
class LoginScreen extends StatefulWidget {
  final AppState state;
  const LoginScreen({super.key, required this.state});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  /// Capture builds only. The release workflow never passes this define, so it
  /// is a compile-time false everywhere a person can install the app.
  static const _capture = bool.fromEnvironment('CAPTURE_FLOW');
  String _step = 'name';
  String _gender = 'male';
  String _q = '';
  String? _coach; // which card the character is explaining: name, gender
  Governorate? _picked; // the governorate chosen on step two
  bool _coachClosed = false;
  final _nameCtrl = TextEditingController();
  final _nameFocus = FocusNode();
  final _gridCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    CharacterController.instance.show(CharacterState.welcome);
    if (_capture) _runCaptureFlow();
    _nameFocus.addListener(() {
      if (_nameFocus.hasFocus) {
        setState(() => _coach = 'name');
        CharacterController.instance.show(CharacterState.nameField);
      }
    });
    // Screenshot helper (web only): ?loginstep=city
    if (kIsWeb && Uri.base.queryParameters['loginstep'] == 'city') {
      _step = 'city';
      _nameCtrl.text = 'سيف';
    }
    if (kIsWeb && Uri.base.queryParameters['gender'] == 'female') _gender = 'female';
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _gridCtrl.dispose();
    super.dispose();
  }

  /// Screenshots need the screens to happen; adb input never reaches this app
  /// on the emulator, so a capture build walks itself on a timer instead.
  void _runCaptureFlow() {
    void at(int secs, VoidCallback f) =>
        Future.delayed(Duration(seconds: secs), () { if (mounted) f(); });
    at(4, () => setState(() {
          _gender = 'female';
          CharacterController.instance.setGender('female');
          CharacterController.instance.show(CharacterState.welcome);
        }));
    at(8, () => setState(() => _coach = 'name'));
    at(11, () => setState(() => _nameCtrl.text = 'Seif'));
    at(14, () => setState(() {
          _coach = null;
          _step = 'city';
        }));
    at(17, () {
      if (_gridCtrl.hasClients) {
        _gridCtrl.animateTo(240,
            duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
      }
    });
    at(20, () => setState(() {
          _picked = kGovernorates.first;
          _coachClosed = true;
        }));
    at(23, () => setState(() => _coachClosed = false));
  }

  /// The pin: the nearest governorate to where the phone is now.
  Future<void> _locateMe() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;
      final pos = await Geolocator.getCurrentPosition();
      var best = kGovernorates.first;
      var bd = double.infinity;
      for (final g in kGovernorates) {
        final d = (g.lat - pos.latitude).abs() + (g.lng - pos.longitude).abs();
        if (d < bd) {
          bd = d;
          best = g;
        }
      }
      if (!mounted) return;
      setState(() {
        _picked = best;
        _coachClosed = true;
      });
    } catch (_) {}
  }

  void _finish(Governorate gov) {
    widget.state.saveProfile(UserProfile(
      name: _nameCtrl.text.trim(),
      gender: _gender,
      governorate: gov,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final name = _step == 'name';
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: _cCream2,
      body: Container(
        color: _cCream2,
        child: SafeArea(
          child: name ? _nameScreen() : _cityScreen(),
        ),
      ),
    );
  }

  // ───────── step 1 ─────────
  Widget _nameScreen() {
    final ready = _nameCtrl.text.trim().isNotEmpty;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
      child: Column(children: [
        // RTL: the first child sits on the right. نور belongs top right and
        // تخطي top left, which is the other way round from how it first shipped.
        Row(children: [
          const Text('نور',
              style: TextStyle(
                  fontFamily: 'Amiri', fontSize: 24, fontWeight: FontWeight.bold, color: _cBrown)),
          const Spacer(),
          GestureDetector(
            onTap: () {
              CharacterController.instance.show(CharacterState.govIntro);
              setState(() => _step = 'city');
            },
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Text('تخطي',
                  style: TextStyle(fontFamily: 'Tajawal', fontSize: 15, color: _cBrown)),
            ),
          ),
        ]),
        const SizedBox(height: 2),
        const Text('أهلًا بيك في نور',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Amiri', fontSize: 34, fontWeight: FontWeight.bold, color: _cInk2)),
        const SizedBox(height: 2),
        const Text('خلّينا نتعرّف عليك الأول.',
            style: TextStyle(fontFamily: 'Tajawal', fontSize: 14, color: _cMuted)),
        if (_coach == null)
          const SizedBox(height: 286, child: CharacterBody(height: 286))
        else
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: CharacterCoach(
              title: _coach == 'name' ? 'اسمك' : 'مين معاك؟',
              text: _coach == 'name'
                  ? 'اكتب الاسم اللي تحب يظهر في التطبيق، وتقدر تغيّره في أي وقت من الإعدادات.'
                  : 'اختار الولد ولا البنت، واللي تختاره يفضل معاك.',
              onClose: () => setState(() => _coach = null),
            ),
          ),
        const SizedBox(height: 6),
        const Align(
          alignment: Alignment.centerRight,
          child: Text('اسمك',
              style: TextStyle(
                  fontFamily: 'Tajawal', fontSize: 14, fontWeight: FontWeight.w700, color: _cBrown)),
        ),
        const SizedBox(height: 6),
        _nameField(),
        const SizedBox(height: 16),
        const Align(
          alignment: Alignment.centerRight,
          child: Text('مين تحب يكون معاك؟',
              style: TextStyle(
                  fontFamily: 'Tajawal', fontSize: 14, fontWeight: FontWeight.w700, color: _cBrown)),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: _charCard('male', 'ولد', 'assets/images/char/boy/face-1-happy.png')),
          const SizedBox(width: 10),
          Expanded(
              child: _charCard('female', 'بنت', 'assets/images/char/girl/face-1-happy.png')),
        ]),
        const SizedBox(height: 18),
        _startButton(ready),
      ]),
        ),
      ),
    );
  }

  /// One companion choice: a selection ring, the word, and the face that goes
  /// with it. The chosen one gets the brown frame and a filled check.
  Widget _charCard(String g, String label, String face) {
    final sel = _gender == g;
    return GestureDetector(
      onTap: () => setState(() {
        _gender = g;
        CharacterController.instance.setGender(g);
        // The welcome screen keeps the greeting pose whichever companion is
        // chosen: the girl was left pointing while the boy waved, because the
        // choice state carries the explaining pose.
        CharacterController.instance.show(CharacterState.welcome);
        _coach = 'gender';
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
        decoration: BoxDecoration(
          color: sel ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: sel ? _cBrown : const Color(0x336B482B), width: sel ? 2 : 1.4),
        ),
        child: Row(children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: sel ? _cBrown : Colors.transparent,
              border: Border.all(color: sel ? _cBrown : const Color(0x556B482B), width: 1.6),
            ),
            child: sel ? const Icon(Icons.check_rounded, size: 15, color: Colors.white) : null,
          ),
          const Spacer(),
          Text(label,
              style: const TextStyle(
                  fontFamily: 'Tajawal', fontSize: 15, fontWeight: FontWeight.w700, color: _cInk2)),
          const SizedBox(width: 8),
          ClipOval(child: Image.asset(face, width: 46, height: 46, fit: BoxFit.cover)),
        ]),
      ),
    );
  }

  Widget _startButton(bool ready) => GestureDetector(
        onTap: ready
            ? () {
                CharacterController.instance.show(CharacterState.registerDone);
                setState(() => _step = 'city');
              }
            : null,
        child: AnimatedOpacity(
          opacity: ready ? 1 : 0.55,
          duration: const Duration(milliseconds: 180),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: _cBrown,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Text('يلا نبدأ',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _cCream1)),
          ),
        ),
      );

  Widget _nameField() => Container(
        decoration: BoxDecoration(
          color:  NoorColors.fg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.7), width: 1.5),
        ),
        child: Row(children: [
          const SizedBox(width: 14),
           Icon(Icons.person_outline_rounded, color: NoorColors.accent, size: 22),
          Expanded(
            child: TextField(
              controller: _nameCtrl,
              focusNode: _nameFocus,
              textAlign: TextAlign.center,
              style:  TextStyle(fontFamily: 'Tajawal', fontSize: 17, fontWeight: FontWeight.w600, color: _ink),
              decoration: InputDecoration(
                hintText: 'اكتب اسمك',
                hintStyle: TextStyle(fontFamily: 'Tajawal', color: _brown.withValues(alpha: 0.5)),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (_nameCtrl.text.trim().isNotEmpty) setState(() => _step = 'city');
              },
            ),
          ),
          const SizedBox(width: 36),
        ]),
      );

  // ───────── step 2 ─────────
  Widget _cityScreen() {
    final list = kGovernorates.where((g) => _q.isEmpty || g.name.contains(_q)).toList();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        child: Row(children: [
          GestureDetector(
            onTap: () {
              CharacterController.instance.show(CharacterState.govIntro);
              setState(() => _step = 'name');
            },
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.arrow_forward_rounded, color: _cBrown, size: 24),
            ),
          ),
          const Expanded(
            child: Center(
              child: Text('اختار محافظتك',
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: _cInk2)),
            ),
          ),
          GestureDetector(
            onTap: () => _finish(kGovernorates.first),
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Text('تخطي',
                  style: TextStyle(fontFamily: 'Tajawal', fontSize: 15, color: _cBrown)),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 6),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0x226B482B)),
              ),
              child: TextField(
                onChanged: (v) {
                  setState(() => _q = v.trim());
                  final hits = kGovernorates.where((g) => g.name.contains(_q)).length;
                  CharacterController.instance.show(
                      hits == 0 ? CharacterState.govNoResult : CharacterState.govIntro);
                },
                textAlign: TextAlign.right,
                style: const TextStyle(fontFamily: 'Tajawal', fontSize: 15, color: _cInk2),
                decoration: const InputDecoration(
                  hintText: 'دور على محافظتك',
                  hintStyle: TextStyle(fontFamily: 'Tajawal', color: _cMuted),
                  prefixIcon: Icon(Icons.search_rounded, color: _cMuted),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _locateMe,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: _cCream1,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0x226B482B)),
              ),
              child: const Icon(Icons.place_rounded, color: _cBrown, size: 22),
            ),
          ),
        ]),
      ),
      Expanded(
        child: Stack(children: [
          if (list.isEmpty)
            const Center(
              child: Text('مفيش محافظة بالاسم ده',
                  style: TextStyle(fontFamily: 'Tajawal', color: _cBrown)),
            )
          else
            GridView.builder(
              controller: _gridCtrl,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.45),
              itemCount: list.length,
              itemBuilder: (_, i) => _govChip(list[i]),
            ),
          // The coach floats over the grid on a cream fade and closes the
          // moment a governorate is picked.
          if (!_coachClosed)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                ignoring: false,
                child: Container(
                  padding: const EdgeInsets.only(top: 30),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00FBF5EA), Color(0xFFFBF5EA), Color(0xFFFBF5EA)],
                      stops: [0.0, 0.28, 1.0],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                    child: CharacterCoach(
                      title: 'محافظتك',
                      text: 'اختار محافظتك عشان نظبط مواعيد الصلاة والأذان على توقيت '
                          'مدينتك بالظبط، وتقدر تغيّرها بعدين.',
                      onClose: () => setState(() => _coachClosed = true),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
        child: GestureDetector(
          onTap: _picked == null ? null : () => _finish(_picked!),
          child: AnimatedOpacity(
            opacity: _picked == null ? 0.55 : 1,
            duration: const Duration(milliseconds: 180),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(color: _cBrown, borderRadius: BorderRadius.circular(18)),
              child: const Text('يلا نبدأ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _cCream1)),
            ),
          ),
        ),
      ),
        ]),
      ),
    );
  }

  Widget _govChip(Governorate gov) {
    final sel = _picked?.id == gov.id;
    return GestureDetector(
      onTap: () {
        setState(() {
          _picked = gov;
          _coachClosed = true;
        });
        CharacterController.instance.show(CharacterState.govConfirmed);
      },
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: sel ? _cBrown : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? _cBrown : const Color(0x226B482B)),
        ),
        child: Text(gov.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: sel ? _cCream1 : _cInk2)),
      ),
    );
  }
}
