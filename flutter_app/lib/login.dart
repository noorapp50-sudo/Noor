import 'package:flutter/material.dart';
import 'state.dart';

/// Onboarding — 1:1 port of Login.tsx (step 1: name+gender, step 2: city).
class LoginScreen extends StatefulWidget {
  final AppState state;
  const LoginScreen({super.key, required this.state});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _step = 'name';
  String _gender = 'male';
  final _nameCtrl = TextEditingController();

  static const _goldBtn = LinearGradient(
    colors: [Color(0xFFC19A6B), Color(0xFFD4AA7D), Color(0xFFB8894F)],
    stops: [0.0, 0.5, 1.0],
  );

  void _finish(Governorate gov) {
    widget.state.saveProfile(UserProfile(
      name: _nameCtrl.text.trim(),
      gender: _gender,
      governorate: gov,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 384),
                child: Column(
                  children: [
                    // Mascot
                    SizedBox(
                      height: 180,
                      width: 160,
                      child: Image.asset(
                        _gender == 'female'
                            ? 'assets/images/mascot-female.png'
                            : 'assets/images/mascot.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // App name — gold gradient text
                    ShaderMask(
                      shaderCallback: (r) => const LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          Color(0xFFE8C98A),
                          Color(0xFFC19A6B),
                          Color(0xFFA07840)
                        ],
                      ).createShader(r),
                      child: const Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Text(
                        'نُور',
                        style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: Colors.white),
                      )),
                    ),
                    const Text(
                      'رفيقك الإسلامي الشامل',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 12,
                          letterSpacing: 3,
                          color: Color(0xFF9B7043)),
                    ),
                    const SizedBox(height: 24),
                    if (_step == 'name') _buildNameStep() else _buildCityStep(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x338B6340), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x145D3010), blurRadius: 12, offset: Offset(0, 2)),
        ],
      ),
      child: child,
    );
  }

  Widget _buildNameStep() {
    return _card(
      child: Column(
        children: [
          const Text('أهلاً بك في نور',
              style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3D2007))),
          const SizedBox(height: 16),
          // Gender selector
          Row(
            children: [
              for (final g in ['male', 'female'])
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _gender = g),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        gradient: _gender == g ? _goldBtn : null,
                        color: _gender == g ? null : Colors.white.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _gender == g
                              ? const Color(0xB3C19A6B)
                              : const Color(0x1F8B6340),
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          g == 'male' ? 'ولد' : 'بنت',
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _gender == g
                                ? const Color(0xFF1A0E00)
                                : const Color(0xFF7A4F28),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          // Name field
          TextField(
            controller: _nameCtrl,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontFamily: 'Tajawal', fontSize: 16, color: Color(0xFF3D2007)),
            decoration: InputDecoration(
              hintText: 'اكتب اسمك',
              hintStyle: TextStyle(
                  fontFamily: 'Tajawal',
                  color: const Color(0xFF7A4F28).withValues(alpha: 0.5)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.8),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0x338B6340), width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0x338B6340), width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xB3C19A6B), width: 1.5),
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          // Next button
          GestureDetector(
            onTap: _nameCtrl.text.trim().isEmpty
                ? null
                : () => setState(() => _step = 'city'),
            child: AnimatedOpacity(
              opacity: _nameCtrl.text.trim().isEmpty ? 0.5 : 1,
              duration: const Duration(milliseconds: 200),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: _goldBtn,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x59C19A6B),
                        blurRadius: 24,
                        offset: Offset(0, 4)),
                  ],
                ),
                child: const Center(
                  child: Text('التالي',
                      style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF1A0E00))),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCityStep() {
    return Column(
      children: [
        const Text('اختار محافظتك',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF3D2007))),
        const SizedBox(height: 4),
        const Text('عشان نحسب مواقيت الصلاة صح',
            style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 12,
                color: Color(0xFF7A4F28))),
        const SizedBox(height: 12),
        _card(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.44,
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.95),
              itemCount: kGovernorates.length,
              itemBuilder: (_, i) {
                final gov = kGovernorates[i];
                return GestureDetector(
                  onTap: () => _finish(gov),
                  child: Container(
                    padding: const EdgeInsets.only(top: 10, bottom: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: const Color(0x1F8B6340), width: 1.5),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 44,
                          height: 32,
                          decoration: BoxDecoration(
                            color: const Color(0x148B6340),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(gov.flag,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox.shrink()),
                        ),
                        const SizedBox(height: 6),
                        Text(gov.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF7A4F28))),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
