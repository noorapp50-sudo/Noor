import 'package:flutter/material.dart';
import 'player_studies.dart';

/// The live player.
///
/// This is the design Seif signed off on: the rosette badge, Aref Ruqaa
/// throughout, one generated scene per theme, and a rosette that takes each
/// theme's own fill, ring and ink. It lives in `player_studies.dart` as style 6
/// so the study renders and the shipped screen can never drift apart.
class NowPlayingPage extends StatelessWidget {
  const NowPlayingPage({super.key});

  @override
  Widget build(BuildContext context) => const PlayerStudy(style: 6);
}
