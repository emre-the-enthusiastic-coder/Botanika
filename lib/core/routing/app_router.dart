import 'package:flutter/material.dart';

import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/greenhouse/screens/greenhouse_screen.dart';
import '../../features/scenarios/screens/scenario_screen.dart';

/// Centralized named-route navigation.
class AppRouter {
  AppRouter._();

  // ── Route Names ───────────────────────────────────────────
  static const String onboarding = '/onboarding';
  static const String greenhouse = '/greenhouse';
  static const String scenario = '/scenario';

  // ── Route Generator ───────────────────────────────────────
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case onboarding:
        return _fade(const OnboardingScreen());
      case greenhouse:
        return _fade(const GreenhouseScreen());
      case scenario:
        return _fade(const ScenarioScreen());
      default:
        return _fade(const OnboardingScreen());
    }
  }

  /// Simple fade transition for smooth UX.
  static PageRouteBuilder<dynamic> _fade(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }
}
