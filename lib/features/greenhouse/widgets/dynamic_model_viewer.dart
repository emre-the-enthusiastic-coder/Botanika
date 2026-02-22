import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../../../core/models/plant_archetype.dart';
import '../../../core/utils/app_logger.dart';
import '../../../services/archetype_mapper.dart';
import 'spline_character_view.dart';

/// Dynamic 3D model viewer widget.
///
/// Accepts any `.glb` URL (remote or asset) and renders via model_viewer_plus.
/// Falls back to the animated 2D [SplineCharacterView] when no GLB is available.
class DynamicModelViewer extends StatelessWidget {
  /// Remote or asset GLB URL. If null, shows 2D fallback.
  final String? glbUrl;

  /// Archetype for fallback rendering and model resolution.
  final PlantArchetype archetype;

  /// Species key for 2D fallback character selection.
  final String species;

  /// Optional color tint to apply over the model background.
  final Color? colorTint;

  final double width;
  final double height;

  const DynamicModelViewer({
    super.key,
    this.glbUrl,
    required this.archetype,
    this.species = 'cactus',
    this.colorTint,
    this.width = 300,
    this.height = 340,
  });

  @override
  Widget build(BuildContext context) {
    // ── If we have a GLB URL, render the 3D model ────────────
    if (glbUrl != null && glbUrl!.isNotEmpty) {
      return _build3DViewer();
    }

    // ── Fallback: show animated 2D character ─────────────────
    return _build2DFallback();
  }

  Widget _build3DViewer() {
    AppLogger.info('DynamicModelViewer: Rendering GLB → $glbUrl');

    final isRemote = glbUrl!.startsWith('http');

    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // ── Model Viewer ────────────────────────────────
            ModelViewer(
              src: glbUrl!,
              alt: 'Plant 3D model',
              autoRotate: true,
              autoRotateDelay: 0,
              rotationPerSecond: '30deg',
              cameraControls: true,
              disableZoom: false,
              backgroundColor: Colors.transparent,
              // Only set loading to eager for remote models
              loading: isRemote ? Loading.eager : Loading.auto,
            ),

            // ── Color tint overlay ──────────────────────────
            if (colorTint != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      color: colorTint!.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),

            // ── Loading indicator ───────────────────────────
            if (isRemote)
              Positioned.fill(
                child: _LoadingOverlay(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _build2DFallback() {
    // Map archetype to a drawable species for the 2D painter
    final fallbackSpecies = _archetype2DSpecies(archetype);

    return SplineCharacterView(
      splineUrl: 'placeholder',
      species: fallbackSpecies,
      width: width,
      height: height,
    );
  }

  /// Map archetype to the closest available 2D character.
  /// SplineCharacterView supports: 'cactus', 'orchid', 'sansevieria'
  String _archetype2DSpecies(PlantArchetype archetype) {
    switch (archetype) {
      case PlantArchetype.cactusType:
        return 'cactus';
      case PlantArchetype.floweringType:
        return 'orchid';
      case PlantArchetype.leafyType:
        return 'sansevieria';
      case PlantArchetype.vineType:
        return 'orchid';     // vine → flowering-like visual
      case PlantArchetype.succulentType:
        return 'cactus';     // succulent → cactus-like visual
      case PlantArchetype.treeType:
        return 'sansevieria'; // tree → leafy-like visual
    }
  }
}

/// Animated loading overlay shown while a remote GLB model loads.
class _LoadingOverlay extends StatefulWidget {
  @override
  State<_LoadingOverlay> createState() => _LoadingOverlayState();
}

class _LoadingOverlayState extends State<_LoadingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _opacity = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // Auto-hide after 5 seconds (model should be loaded by then)
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();

    return Center(
      child: FadeTransition(
        opacity: _opacity,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 10),
              Text(
                'Loading 3D model...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
