import 'package:flutter/material.dart';

import '../../features/auth/screens/login_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/greenhouse/screens/greenhouse_screen.dart';
import '../../features/scenarios/screens/scenario_screen.dart';
import '../utils/log_viewer_screen.dart';

/// Centralized named-route navigation.
class AppRouter {
  AppRouter._();

  // ── Route Names ───────────────────────────────────────────
  static const String login = '/login';
  static const String onboarding = '/onboarding';
  static const String greenhouse = '/greenhouse';
  static const String scenario = '/scenario';
  static const String logs = '/logs';

  // ── Route Generator ───────────────────────────────────────
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case login:
        return _gameSlide(const LoginScreen());
      case onboarding:
        return _gameSlide(const OnboardingScreen());
      case greenhouse:
        return _gameSlide(const GreenhouseScreen());
      case scenario:
        return _gameSlide(const ScenarioScreen());
      case logs:
        return _gameSlide(const LogViewerScreen());
      default:
        return _gameSlide(const LoginScreen());
    }
  }

  /// Game-like slide + fade transition.
  static PageRouteBuilder<dynamic> _gameSlide(Widget page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        final offsetTween = Tween<Offset>(
          begin: const Offset(0.08, 0),
          end: Offset.zero,
        );

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: offsetTween.animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
    );
  }
}
