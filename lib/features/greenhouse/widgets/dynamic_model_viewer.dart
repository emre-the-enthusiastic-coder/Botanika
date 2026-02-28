import 'dart:io';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../../../core/models/plant_archetype.dart';
import '../../../core/utils/app_logger.dart';

/// Smart plant display widget with three tiers:
///
///   Tier 1 — [modelStatus == 'pending']
///     Shows a static illustration (assets/images/plant_sprout.png).
///     Displayed instantly — no loading time, always works offline.
///
///   Generating — [modelStatus == 'generating']
///     Shows Tier 1 image + a "3D model being crafted" badge overlay.
///
///   Tier 2 — [modelStatus == '3d_ready', glbUrl != null]
///     Renders the personalised GLB from Firebase Storage via model_viewer_plus.
///     Fades in when the Firestore stream notifies that the model is ready.
class DynamicModelViewer extends StatelessWidget {
  final String? glbUrl;
  final String modelStatus; // 'pending' | 'generating' | '3d_ready'
  final PlantArchetype archetype;
  final String species;
  final Color? colorTint;
  final double width;
  final double height;

  const DynamicModelViewer({
    super.key,
    this.glbUrl,
    this.modelStatus = 'pending',
    required this.archetype,
    this.species = 'cactus',
    this.colorTint,
    this.width = 300,
    this.height = 340,
  });

  @override
  Widget build(BuildContext context) {
    if (modelStatus == '3d_ready' && glbUrl != null && glbUrl!.isNotEmpty) {
      if (glbUrl!.toLowerCase().endsWith('.jpg') || glbUrl!.toLowerCase().endsWith('.png')) {
        return _buildImageViewer();
      }
      return _build3DViewer();
    }

    // Tier 1 + generating: show illustration (with optional badge)
    return _buildTier1(isGenerating: modelStatus == 'generating');
  }

  // ── Tier 1 ────────────────────────────────────────────────

  Widget _buildTier1({bool isGenerating = false}) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Animated entrance
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.85, end: 1.0),
            duration: const Duration(milliseconds: 600),
            curve: Curves.elasticOut,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: _PlantIllustration(
              species: species,
              width: width,
              height: height,
              colorTint: colorTint,
            ),
          ),

          // Generating badge — bottom of the card
          if (isGenerating)
            Positioned(
              bottom: 12,
              child: _GeneratingBadge(),
            ),
        ],
      ),
    );
  }

  // ── Image Viewer (Tier 2 for 2D Generation) ───────────────

  Widget _buildImageViewer() {
    AppLogger.info('DynamicModelViewer: Rendering Image → $glbUrl');
    final isNetwork = glbUrl!.startsWith('http');
    
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: isNetwork 
          ? Image.network(glbUrl!, fit: BoxFit.cover)
          : Image.asset(glbUrl!, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) {
               // Fallback if the path is a local file path
               return Image.file(File(glbUrl!), fit: BoxFit.cover);
            }),
      ),
    );
  }

  // ── Tier 2 (3D) ───────────────────────────────────────────

  Widget _build3DViewer() {
    AppLogger.info('DynamicModelViewer: Rendering GLB → $glbUrl');
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            ModelViewer(
              src: glbUrl!,
              alt: 'Plant 3D model',
              autoRotate: true,
              autoRotateDelay: 0,
              rotationPerSecond: '30deg',
              cameraControls: true,
              disableZoom: false,
              backgroundColor: Colors.transparent,
              loading: Loading.eager,
            ),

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

            // Short loading overlay while model_viewer loads the GLB
            Positioned.fill(child: _ModelLoadingOverlay()),
          ],
        ),
      ),
    );
  }
}

// ── Plant Illustration (Tier 1) ───────────────────────────────

class _PlantIllustration extends StatefulWidget {
  final String species;
  final double width;
  final double height;
  final Color? colorTint;

  const _PlantIllustration({
    required this.species,
    required this.width,
    required this.height,
    this.colorTint,
  });

  @override
  State<_PlantIllustration> createState() => _PlantIllustrationState();
}

class _PlantIllustrationState extends State<_PlantIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce;
  late final Animation<double> _offset;

  @override
  void initState() {
    super.initState();
    _bounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _offset = Tween<double>(begin: -6, end: 6).animate(
      CurvedAnimation(parent: _bounce, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offset,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, _offset.value),
        child: child,
      ),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: _bgColor(widget.species).withValues(alpha: 0.15),
          border: Border.all(
            color: _bgColor(widget.species).withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/plant_sprout.png',
              width: widget.width * 0.7,
              height: widget.height * 0.62,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Icon(
                Icons.local_florist_rounded,
                size: widget.height * 0.4,
                color: _bgColor(widget.species),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _label(widget.species),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _bgColor(widget.species),
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _bgColor(String species) {
    switch (species) {
      case 'cactus':
        return const Color(0xFF6DBF67);
      case 'orchid':
        return const Color(0xFFCE93D8);
      default:
        return const Color(0xFF4CAF50);
    }
  }

  String _label(String species) {
    switch (species) {
      case 'cactus':   return '🌵  Your Cactus';
      case 'orchid':   return '🌸  Your Orchid';
      default:         return '🌿  Your Plant';
    }
  }
}

// ── Generating Badge ──────────────────────────────────────────

class _GeneratingBadge extends StatefulWidget {
  @override
  State<_GeneratingBadge> createState() => _GeneratingBadgeState();
}

class _GeneratingBadgeState extends State<_GeneratingBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.6, end: 1.0)
          .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF2E7D32),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4CAF50).withValues(alpha: 0.4),
              blurRadius: 8,
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 7),
            Text(
              'Crafting your 3D model…',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tier 2 Loading Overlay ────────────────────────────────────

class _ModelLoadingOverlay extends StatefulWidget {
  @override
  State<_ModelLoadingOverlay> createState() => _ModelLoadingOverlayState();
}

class _ModelLoadingOverlayState extends State<_ModelLoadingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return Center(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.4, end: 1.0)
            .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              ),
              SizedBox(width: 10),
              Text('Loading 3D model…',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
