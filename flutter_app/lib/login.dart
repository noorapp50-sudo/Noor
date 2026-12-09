import 'theme.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'state.dart';

final _ink = NoorColors.panel2;
final _brown = NoorColors.border;
const _line = Color(0x338B6340);
final _goldBtn = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [NoorColors.accentSoft, NoorColors.border, NoorColors.border],
);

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
        decoration:  BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-0.6, -1),
            end: Alignment(0.6, 1),
            colors: [NoorColors.fg, NoorColors.mutedFg, NoorColors.fg],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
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

  Widget _title() => Column(children: [
        ShaderMask(
          shaderCallback: (r) =>  LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [NoorColors.accent, NoorColors.accentDeep, NoorColors.accentDeep],
          ).createShader(r),
          child:  Padding(
            padding: EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Text('نُور',
                style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ),
        ),
         Text('رفيقك الإسلامي الشامل',
            style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, letterSpacing: 2, color: NoorColors.accentDeep)),
      ]);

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

  Widget _goldButton(String label, VoidCallback? onTap, {IconData? icon}) {
    final on = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: on ? 1 : 0.5,
        duration: const Duration(milliseconds: 200),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            gradient: _goldBtn,
            borderRadius: BorderRadius.circular(16),
            boxShadow:  [BoxShadow(color: NoorColors.accent.withValues(alpha: 0.35), blurRadius: 22, offset: Offset(0, 6))],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(label,
                style:  TextStyle(
                    fontFamily: 'Tajawal', fontWeight: FontWeight.w800, fontSize: 17, color: NoorColors.onAccent)),
            if (icon != null) ...[
              const SizedBox(width: 8),
              Icon(icon, size: 20, color:  NoorColors.panel2),
            ],
          ]),
        ),
      ),
    );
  }

  // ───────── step 1 ─────────
  Widget _nameScreen() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(children: [
            _halo(
              230,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: SizedBox(
                  key: ValueKey(_gender),
                  height: 190,
                  child: Image.asset(_mascot, fit: BoxFit.contain),
                ),
              ),
            ),
            _title(),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: _line, width: 1.5),
                boxShadow:  [BoxShadow(color: Color(0x1F5D3010), blurRadius: 24, offset: Offset(0, 8))],
              ),
              child: Column(children: [
                 Text('أهلاً بك في نور',
                    style: TextStyle(fontFamily: 'Tajawal', fontSize: 21, fontWeight: FontWeight.w800, color: _ink)),
                const SizedBox(height: 4),
                 Text('عرّفنا بنفسك عشان نجهّز تطبيقك',
                    style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: _brown)),
                const SizedBox(height: 18),
                Row(children: [
                  for (final g in ['male', 'female']) Expanded(child: _genderCard(g)),
                ]),
                const SizedBox(height: 16),
                _nameField(),
                const SizedBox(height: 18),
                _goldButton(
                  'التالي',
                  _nameCtrl.text.trim().isEmpty ? null : () => setState(() => _step = 'city'),
                  icon: Icons.arrow_back_rounded,
                ),
              ]),
            ),
            const SizedBox(height: 18),
            _dots(0),
          ]),
        ),
      ),
    );
  }

  Widget _genderCard(String g) {
    final sel = _gender == g;
    final male = g == 'male';
    return GestureDetector(
      onTap: () => setState(() => _gender = g),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
        decoration: BoxDecoration(
          gradient: sel
              ?  LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [NoorColors.fg, NoorColors.accentSoft])
              : null,
          color: sel ? null : Colors.white.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: sel ?  NoorColors.border : _line, width: sel ? 2 : 1.5),
          boxShadow: sel ?  [BoxShadow(color: NoorColors.accent.withValues(alpha: 0.25), blurRadius: 14, offset: Offset(0, 4))] : null,
        ),
        child: Column(children: [
          SizedBox(
            height: 64,
            child: Opacity(
              opacity: sel ? 1 : 0.7,
              child: Image.asset(male ? 'assets/images/mascot.png' : 'assets/images/mascot-female.png',
                  fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 6),
          Text(male ? 'ولد' : 'بنت',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: sel ?  NoorColors.panel2 : _brown)),
        ]),
      ),
    );
  }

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
            onChanged: (v) => setState(() => _q = v.trim()),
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
      onTap: () => _finish(gov),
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
