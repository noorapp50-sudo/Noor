import 'theme.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'state.dart';
import 'character.dart';

final _ink = NoorColors.panel2;
final _brown = NoorColors.border;
const _line = Color(0x338B6340);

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
  String _step = 'name';
  String _gender = 'male';
  String _q = '';
  final _nameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    CharacterController.instance.show(CharacterState.welcome);
    // Screenshot helper (web only): ?loginstep=city
    if (kIsWeb && Uri.base.queryParameters['loginstep'] == 'city') {
      _step = 'city';
      _nameCtrl.text = 'سيف';
    }
    if (kIsWeb && Uri.base.queryParameters['gender'] == 'female') _gender = 'female';
  }

  void _finish(Governorate gov) {
    widget.state.saveProfile(UserProfile(
      name: _nameCtrl.text.trim(),
      gender: _gender,
      governorate: gov,
    ));
  }

  String get _mascot =>
      _gender == 'female' ? 'assets/images/mascot-female.png' : 'assets/images/mascot.png';

  @override
  Widget build(BuildContext context) {
    final name = _step == 'name';
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        color: _cCream2,
        child: SafeArea(
          child: name ? _nameScreen() : _cityScreen(),
        ),
      ),
    );
  }

  // ───────── shared bits ─────────
  Widget _halo(double size, {required Widget child}) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [
             NoorColors.fg.withValues(alpha: 0.95),
             NoorColors.accentSoft.withValues(alpha: 0.35),
            const Color(0x00EBD3A0),
          ], stops: const [0.0, 0.62, 1.0]),
        ),
        child: child,
      );

  Widget _dots(int active) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < 2; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == active ? 26 : 8,
              height: 8,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: i == active ?  NoorColors.accent : const Color(0x338B6340),
              ),
            ),
        ],
      );

  // ───────── step 1 ─────────
  Widget _nameScreen() {
    final ready = _nameCtrl.text.trim().isNotEmpty;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
      child: Column(children: [
        Row(children: [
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
          const Spacer(),
          const Text('نور',
              style: TextStyle(
                  fontFamily: 'Amiri', fontSize: 24, fontWeight: FontWeight.bold, color: _cBrown)),
        ]),
        const SizedBox(height: 2),
        const Text('أهلًا بيك في نور',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Amiri', fontSize: 34, fontWeight: FontWeight.bold, color: _cInk2)),
        const SizedBox(height: 2),
        const Text('خلّينا نتعرّف عليك الأول.',
            style: TextStyle(fontFamily: 'Tajawal', fontSize: 14, color: _cMuted)),
        const SizedBox(height: 286, child: CharacterBody(height: 286)),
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
        CharacterController.instance.show(CharacterState.pickCompanion);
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
    final n = _nameCtrl.text.trim();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
        child: Row(children: [
          IconButton(
            onPressed: () => setState(() => _step = 'name'),
            icon:  Icon(Icons.arrow_forward_rounded, color: _brown),
          ),
          Expanded(child: _dots(1)),
          const SizedBox(width: 48),
        ]),
      ),
      SizedBox(
        height: 118,
        child: _halo(150, child: SizedBox(height: 108, child: Image.asset(_mascot, fit: BoxFit.contain))),
      ),
      const SizedBox(height: 4),
      Text(n.isEmpty ? 'اختار محافظتك' : 'أهلاً يا $n',
          style:  TextStyle(fontFamily: 'Tajawal', fontSize: 20, fontWeight: FontWeight.w800, color: _ink)),
      const SizedBox(height: 2),
       Text('اختار محافظتك عشان نحسب مواقيت الصلاة صح',
          style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: _brown)),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
        child: Container(
          decoration: BoxDecoration(
            color:  NoorColors.fg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _line, width: 1.5),
          ),
          child: TextField(
            onChanged: (v) {
              setState(() => _q = v.trim());
              final hits = kGovernorates.where((g) => g.name.contains(_q)).length;
              CharacterController.instance.show(
                  hits == 0 ? CharacterState.govNoResult : CharacterState.govIntro);
            },
            style:  TextStyle(fontFamily: 'Tajawal', fontSize: 15, color: _ink),
            decoration: InputDecoration(
              hintText: 'ابحث عن محافظتك',
              hintStyle: TextStyle(fontFamily: 'Tajawal', color: _brown.withValues(alpha: 0.5)),
              prefixIcon:  Icon(Icons.search_rounded, color: NoorColors.accent),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
        ),
      ),
      Expanded(
        child: list.isEmpty
            ?  Center(
                child: Text('مفيش محافظة بالاسم ده', style: TextStyle(fontFamily: 'Tajawal', color: _brown)))
            : GridView.builder(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.04),
                itemCount: list.length,
                itemBuilder: (_, i) => _govCard(list[i]),
              ),
      ),
    ]);
  }

  Widget _govCard(Governorate gov) {
    return GestureDetector(
      onTap: () {
        CharacterController.instance.show(CharacterState.govConfirmed);
        _finish(gov);
      },
      child: Container(
        decoration: BoxDecoration(
          color:  NoorColors.fg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line, width: 1.5),
          boxShadow:  [BoxShadow(color: Color(0x1A5D3010), blurRadius: 10, offset: Offset(0, 3))],
        ),
        padding: const EdgeInsets.fromLTRB(7, 7, 7, 6),
        child: Column(children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color:  NoorColors.accent.withValues(alpha: 0.4), width: 1),
                color: const Color(0x148B6340),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(gov.flag,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>  Icon(Icons.location_city_rounded, color: _brown)),
            ),
          ),
          const SizedBox(height: 6),
          Text(gov.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style:  TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.w800, color: _ink)),
        ]),
      ),
    );
  }
}
