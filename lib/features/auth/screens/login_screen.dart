import 'package:flutter/material.dart';

import '../../../core/routing/app_router.dart';
import '../../../core/utils/test_gesture_detector.dart';
import '../../../services/firebase_auth_service.dart';
import '../../../services/guest_auth_service.dart';
import '../../../shared/widgets/botanika_button.dart';
import '../../../shared/widgets/gradient_background.dart';

/// Entry screen — shown at app launch when the user is not authenticated.
/// Offers Google Sign-In and Anonymous (guest) sign-in.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // If the user is already signed in, skip this screen immediately.
    if (FirebaseAuthService.currentUser != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pushReplacementNamed(context, AppRouter.onboarding);
        }
      });
    }
  }

  // ── Handlers ─────────────────────────────────────────────

  Future<void> _handleGoogleSignIn() async {
    setState(() => _loading = true);
    try {
      final user = await FirebaseAuthService.signInWithGoogle();
      if (user != null && mounted) {
        Navigator.pushReplacementNamed(context, AppRouter.onboarding);
      }
    } catch (e) {
      if (mounted) {
        _showError('Google ile giriş başarısız. Lütfen tekrar deneyin.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleGuestSignIn() async {
    setState(() => _loading = true);
    try {
      // Try Firebase anonymous sign-in first.
      // Falls back to pure device-ID guest if Firebase is unavailable.
      await FirebaseAuthService.signInAnonymously();
    } catch (_) {
      // Firebase anonymous auth not enabled or unavailable →
      // GuestAuthService device-ID flow is already sufficient.
      try {
        await GuestAuthService.ensureGuestUser();
      } catch (_) {
        // Even Supabase unavailable — still let user into the app.
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        Navigator.pushReplacementNamed(context, AppRouter.onboarding);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    return TestGestureDetector(
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: GradientBackground(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: screenHeight * 0.85),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 32),
                    // ── Logo / Branding ─────────────────────
                    const _LogoSection(),
                    const SizedBox(height: 48),

                    // ── Sign-in Buttons ─────────────────────
                    if (_loading)
                      const CircularProgressIndicator()
                    else ...[
                      BotanikaButton(
                        label: 'Google ile Giriş Yap',
                        icon: Icons.login_rounded,
                        onPressed: _handleGoogleSignIn,
                      ),
                      const SizedBox(height: 16),
                      BotanikaButton(
                        label: 'Misafir olarak devam et',
                        icon: Icons.person_outline_rounded,
                        color: Colors.grey.shade600,
                        onPressed: _handleGuestSignIn,
                      ),
                    ],

                    const SizedBox(height: 32),
                    Text(
                      'Devam ederek Gizlilik Politikamızı\nve Kullanım Koşullarımızı kabul etmiş olursunuz.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Logo Section ──────────────────────────────────────────────

class _LogoSection extends StatelessWidget {
  const _LogoSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.local_florist_rounded,
            color: Colors.white,
            size: 52,
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Botanika',
          style: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Bitkini tara, dijital evcil hayvanını büyüt.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: Colors.white.withValues(alpha: 0.85),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
