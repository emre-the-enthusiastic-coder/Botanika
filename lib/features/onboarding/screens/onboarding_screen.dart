import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/plant_archetype.dart';
import '../../../core/utils/test_gesture_detector.dart';
import '../../../shared/widgets/game_bottom_nav.dart';
import '../../../shared/widgets/gradient_background.dart';
import '../../../services/archetype_mapper.dart';
import '../../../services/genkit_service.dart';
import '../../../core/utils/app_logger.dart';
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

  /// Entry point: on mobile shows camera/gallery chooser; on web goes straight to gallery.
  Future<void> _startScanPipeline() async {
    if (kIsWeb) {
      // Web has no camera access — go straight to gallery.
      await _runScanWithSource(ImageSource.gallery);
    } else {
      await _showImageSourceSheet();
    }
  }

  /// Bottom sheet to let the user pick between camera and gallery.
  Future<void> _showImageSourceSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const Text(
                '📷  Scan your plant',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1B1B1F),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'How do you want to add the photo?',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textSecondary.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 24),

              // Camera option
              _SourceTile(
                icon: Icons.camera_alt_rounded,
                iconColor: const Color(0xFF4CAF50),
                label: 'Take a Photo',
                subtitle: 'Open camera for a live shot',
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _runScanWithSource(ImageSource.camera);
                },
              ),
              const SizedBox(height: 12),

              // Gallery option
              _SourceTile(
                icon: Icons.photo_library_rounded,
                iconColor: const Color(0xFF2196F3),
                label: 'Choose from Gallery',
                subtitle: 'Pick an existing photo',
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _runScanWithSource(ImageSource.gallery);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  /// Picks a photo from [source] and runs the full compress → identify → reveal pipeline.
  Future<void> _runScanWithSource(ImageSource source) async {
    final notifier = ref.read(scanProvider.notifier);
    notifier.reset();

    // 1. Pick image
    notifier.setPicking();
    final XFile? photo = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );

    if (photo == null) {
      notifier.reset();
      return;
    }

    // 2. Compress image to < 300 KB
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

    // 3. AI Analysis with Genkit (Identify + Generate Avatar)
    notifier.setScanning();
    if (!mounted) return;

    _showScanDialog();

    String species = 'unknown';
    String? finalImageUrl;

    try {
      final result = await GenkitService.analyzeAndGeneratePlant(compressed);
      
      // Map to archetype for any default behaviors
      species = _normalizeSpeciesForGameplay(result.species);

      if (result.imageBytes != null) {
        // We use a temporary plant ID or let the greenhouse handle DB insertion.
        // But for testing purposes, since we don't have plantId yet, we can use a timestamp
        final tempId = DateTime.now().millisecondsSinceEpoch.toString();
        finalImageUrl = await GenkitService.saveGeneratedImage(result.imageBytes!, tempId);
      }
    } catch (e) {
      AppLogger.error('Scan pipeline error', e);
      if (mounted) {
        Navigator.of(context).pop(); // close dialog
        notifier.setError('Could not analyze plant. Let us try again.');
      }
      return;
    }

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
        // We pass the generated character image path here instead of the 3D model
        'model_path': finalImageUrl ?? _resolveModelPath(species),
        'is_image': true, // flag to inform greenhouse this is an image, not a GLB
      },
    );
  }

  /// Normalizes any detected species to gameplay-supported keys.
  ///
  /// The greenhouse/scenario loop currently supports: cactus, orchid, sansevieria.
  String _normalizeSpeciesForGameplay(String? detectedSpecies) {
    final result = ArchetypeMapper.mapSpecies(detectedSpecies);
    switch (result.archetype) {
      case PlantArchetype.cactusType:
      case PlantArchetype.succulentType:
        return 'cactus';
      case PlantArchetype.floweringType:
      case PlantArchetype.vineType:
        return 'orchid';
      case PlantArchetype.leafyType:
      case PlantArchetype.treeType:
        return 'sansevieria';
    }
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

    return TestGestureDetector(
      child: Scaffold(
        bottomNavigationBar: const GameBottomNav(currentRoute: AppRouter.onboarding),
        body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 24),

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

              const Spacer(),

              // ── Error message (if any) + Footer ────────
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (scanState.status == ScanStatus.error)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(32, 0, 32, 12),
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
                    Text(
                      'No account needed — just scan & play!',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Instagram-like bottom scan action ─────
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: AnimatedBuilder(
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
                      width: 90,
                      height: 90,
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
                            blurRadius: 20,
                            spreadRadius: 2,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        size: 38,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
}

/// A tappable row used in the image-source chooser sheet.
class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F8F8),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFEEEEEE)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B1B1F),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: Color(0xFFBDBDBD), size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
