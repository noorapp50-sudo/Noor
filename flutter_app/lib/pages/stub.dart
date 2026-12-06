import 'package:flutter/material.dart';
import '../theme.dart';

/// Placeholder for screens not yet rebuilt.
class StubPage extends StatelessWidget {
  final String title;
  const StubPage({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        title,
        style: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 28,
          color: context.noorFg.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}
