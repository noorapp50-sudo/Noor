import 'package:flutter/material.dart';

/// One slice of the player with the reciter line set in Aref Ruqaa, so the
/// face can be judged at a size its letterforms actually survive.
class ReciterRuqaa extends StatelessWidget {
  const ReciterRuqaa({super.key});
  @override
  Widget build(BuildContext context) {
    const cream = Color(0xFFF3EADA);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0E14),
        body: Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/player/night_sky.webp',
              fit: BoxFit.cover, alignment: Alignment.bottomCenter),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xB30A0E14), Color(0xF20A0E14)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(38, 40, 38, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('الكهف',
                    style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 54,
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                        color: cream)),
                const SizedBox(height: 6),
                Text('مشاري راشد العفاسي',
                    style: TextStyle(
                        fontFamily: 'NoorTitle',
                        fontSize: 27,
                        height: 1.6,
                        color: cream.withValues(alpha: 0.88))),
                const SizedBox(height: 26),
                Container(height: 1, color: const Color(0x55C9A24A)),
                const SizedBox(height: 10),
                Text('حجم السطر ٢٧ — عارف رقعة',
                    style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 10,
                        color: cream.withValues(alpha: 0.55))),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
