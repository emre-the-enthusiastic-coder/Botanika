import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/gradient_background.dart';
import '../providers/onboarding_providers.dart';
import '../widgets/scan_animation_dialog.dart';
import '../widgets/poof_reveal_overlay.dart';

/// Onboarding Screen — Guest-first: Big Camera Button → Scan → POOF → Greenhouse.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();

  late final AnimationController _bounceController;
  late final Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    // Gentle idle bounce on the camera button
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _bounceAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  // ── Scan Pipeline ─────────────────────────────────────────
  Future<void> _startScanPipeline() async {
    final notifier = ref.read(scanProvider.notifier);
    notifier.reset();

    // 1. Pick image
    notifier.setPicking();
    final XFile? photo = await _picker.pickImage(
      source: ImageSource.gallery, // Use .camera on real device
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
    );

    if (photo == null) {
      notifier.reset();
      return;
    }

    // 2. Compress image to < 300KB
    notifier.setCompressing(await photo.readAsBytes());
    final Uint8List? compressed = await FlutterImageCompress.compressWithFile(
      photo.path,
      minWidth: 512,
      minHeight: 512,
      quality: 60,
    );

    if (compressed == null) {
      notifier.setError('Failed to compress image.');
      return;
    }

    // 3. Show laser scan animation + mock API call
    notifier.setScanning();
    if (!mounted) return;

    _showScanDialog();

    // Mock API: simulate 2-second Plant.id call → returns 'cactus'
    final species = await _mockPlantIdApi();

    // 4. Close scan dialog
    if (mounted) Navigator.of(context).pop();

    // 5. Show POOF reveal
    notifier.setDone(species);
    if (!mounted) return;

    await _showPoofReveal(species);

    // 6. Navigate to greenhouse
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      AppRouter.greenhouse,
      arguments: {
        'species': species,
        'model_path': _resolveModelPath(species),
      },
    );
  }

  /// Mock Plant.id API — always returns 'cactus' after 2 seconds.
  Future<String> _mockPlantIdApi() async {
    await Future.delayed(const Duration(seconds: 2));
    return 'cactus';
  }

  /// Resolve species to local Spline model path.
  String _resolveModelPath(String species) {
    return AppConstants.speciesModelMap[species] ?? AppConstants.fallbackModel;
  }

  void _showScanDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (_) => const ScanAnimationDialog(
        statusText: '🔬 Scanning your plant...',
      ),
    );
  }

  Future<void> _showPoofReveal(String species) async {
    await showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      pageBuilder: (_, __, ___) => PoofRevealOverlay(
        speciesName: species,
        onComplete: () => Navigator.of(context).pop(),
      ),
    );
  }

  // ── UI ─────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final scanState = ref.watch(scanProvider);

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 2),

              // ── Title ─────────────────────────────────
              const Text(
                '🌱 Botanika',
                style: TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2E7D32),
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Scan a plant. Grow a friend.',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary.withValues(alpha: 0.8),
                ),
              ),

              const Spacer(flex: 3),

              // ── Massive Camera Button ─────────────────
              AnimatedBuilder(
                animation: _bounceAnimation,
                builder: (_, child) => Transform.scale(
                  scale: _bounceAnimation.value,
                  child: child,
                ),
                child: GestureDetector(
                  onTap: scanState.status == ScanStatus.idle
                      ? _startScanPipeline
                      : null,
                  child: Container(
                    width: 160,
                    height: 160,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF66BB6A), Color(0xFF2E7D32)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4CAF50).withValues(alpha: 0.4),
                          blurRadius: 24,
                          spreadRadius: 4,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_alt_rounded,
                            size: 52, color: Colors.white),
                        SizedBox(height: 6),
                        Text(
                          'SCAN',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const Spacer(flex: 2),

              // ── Error message (if any) ────────────────
              if (scanState.status == ScanStatus.error)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.error.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      scanState.errorMessage ?? 'Something went wrong.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppTheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

              const Spacer(),

              // ── Footer hint ───────────────────────────
              Padding(
                padding: const EdgeInsets.only(bottom: 32),
                child: Text(
                  'No account needed — just scan & play!',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
