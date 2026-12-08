import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'state.dart';

const _ink = Color(0xFF3D2007);
const _brown = Color(0xFF7A4F28);
const _line = Color(0x338B6340);
const _goldBtn = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFF1D9A0), Color(0xFFD4AA7D), Color(0xFFB8894F)],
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
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-0.6, -1),
            end: Alignment(0.6, 1),
            colors: [Color(0xFFF8EDD8), Color(0xFFEAD9B5), Color(0xFFF5ECD0)],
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
            const Color(0xFFFFF6DC).withValues(alpha: 0.95),
            const Color(0xFFEBD3A0).withValues(alpha: 0.35),
            const Color(0x00EBD3A0),
          ], stops: const [0.0, 0.62, 1.0]),
        ),
        child: child,
      );

  Widget _title() => Column(children: [
        ShaderMask(
          shaderCallback: (r) => const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFFC9A064), Color(0xFFA07840), Color(0xFF8A6330)],
          ).createShader(r),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Text('نُور',
                style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
          ),
        ),
        const Text('رفيقك الإسلامي الشامل',
            style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, letterSpacing: 2, color: Color(0xFF9B7043))),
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
                color: i == active ? const Color(0xFFC19A6B) : const Color(0x338B6340),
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
            boxShadow: const [BoxShadow(color: Color(0x59C19A6B), blurRadius: 22, offset: Offset(0, 6))],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(label,
                style: const TextStyle(
                    fontFamily: 'Tajawal', fontWeight: FontWeight.w800, fontSize: 17, color: Color(0xFF2A1A08))),
            if (icon != null) ...[
              const SizedBox(width: 8),
              Icon(icon, size: 20, color: const Color(0xFF2A1A08)),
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
                boxShadow: const [BoxShadow(color: Color(0x1F5D3010), blurRadius: 24, offset: Offset(0, 8))],
              ),
              child: Column(children: [
                const Text('أهلاً بك في نور',
                    style: TextStyle(fontFamily: 'Tajawal', fontSize: 21, fontWeight: FontWeight.w800, color: _ink)),
                const SizedBox(height: 4),
                const Text('عرّفنا بنفسك عشان نجهّز تطبيقك',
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
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFF6E3B4), Color(0xFFD9B27C)])
              : null,
          color: sel ? null : Colors.white.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: sel ? const Color(0xFFB8894F) : _line, width: sel ? 2 : 1.5),
          boxShadow: sel ? const [BoxShadow(color: Color(0x40C19A6B), blurRadius: 14, offset: Offset(0, 4))] : null,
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
                  color: sel ? const Color(0xFF2A1A08) : _brown)),
        ]),
      ),
    );
  }

  Widget _nameField() => Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFFCF4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xB3C19A6B), width: 1.5),
        ),
        child: Row(children: [
          const SizedBox(width: 14),
          const Icon(Icons.person_outline_rounded, color: Color(0xFFC19A6B), size: 22),
          Expanded(
            child: TextField(
              controller: _nameCtrl,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Tajawal', fontSize: 17, fontWeight: FontWeight.w600, color: _ink),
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
            icon: const Icon(Icons.arrow_forward_rounded, color: _brown),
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
          style: const TextStyle(fontFamily: 'Tajawal', fontSize: 20, fontWeight: FontWeight.w800, color: _ink)),
      const SizedBox(height: 2),
      const Text('اختار محافظتك عشان نحسب مواقيت الصلاة صح',
          style: TextStyle(fontFamily: 'Tajawal', fontSize: 13, color: _brown)),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFFFFCF4),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _line, width: 1.5),
          ),
          child: TextField(
            onChanged: (v) => setState(() => _q = v.trim()),
            style: const TextStyle(fontFamily: 'Tajawal', fontSize: 15, color: _ink),
            decoration: InputDecoration(
              hintText: 'ابحث عن محافظتك',
              hintStyle: TextStyle(fontFamily: 'Tajawal', color: _brown.withValues(alpha: 0.5)),
              prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFFC19A6B)),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
        ),
      ),
      Expanded(
        child: list.isEmpty
            ? const Center(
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
          color: const Color(0xFFFFFCF4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _line, width: 1.5),
          boxShadow: const [BoxShadow(color: Color(0x1A5D3010), blurRadius: 10, offset: Offset(0, 3))],
        ),
        padding: const EdgeInsets.fromLTRB(7, 7, 7, 6),
        child: Column(children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: const Color(0x66C19A6B), width: 1),
                color: const Color(0x148B6340),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(gov.flag,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.location_city_rounded, color: _brown)),
            ),
          ),
          const SizedBox(height: 6),
          Text(gov.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Tajawal', fontSize: 12.5, fontWeight: FontWeight.w800, color: _ink)),
        ]),
      ),
    );
  }
}
