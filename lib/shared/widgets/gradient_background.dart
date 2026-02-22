import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// Full-screen pastel gradient background.
/// Uses SizedBox.expand so it always fills 100% of the Scaffold body.
class GradientBackground extends StatelessWidget {
  final Widget child;

  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: child,
      ),
    );
  }
}
