import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Animated "Laser Scan → POOF!" overlay dialog.
/// Shows a spinning laser ring that transforms into a confetti burst.
class ScanAnimationDialog extends StatefulWidget {
  final String statusText;

  const ScanAnimationDialog({
    super.key,
    this.statusText = 'Scanning...',
  });

  @override
  State<ScanAnimationDialog> createState() => _ScanAnimationDialogState();
}

class _ScanAnimationDialogState extends State<ScanAnimationDialog>
    with TickerProviderStateMixin {
  late final AnimationController _rotateController;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // Spinning laser ring
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    // Pulsing glow
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _rotateController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Spinning Laser Ring ────────────────────────
          AnimatedBuilder(
            animation: _rotateController,
            builder: (_, child) {
              return Transform.rotate(
                angle: _rotateController.value * 2 * math.pi,
                child: child,
              );
            },
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (_, __) {
                return Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF4CAF50)
                          .withValues(alpha: _pulseAnimation.value),
                      width: 5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4CAF50)
                            .withValues(alpha: _pulseAnimation.value * 0.5),
                        blurRadius: 30,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      '🌿',
                      style: TextStyle(fontSize: 48),
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 32),

          // ── Status Text ───────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Text(
              widget.statusText,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1B1B1F),
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
