import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Animated plant character widget — fully local, no WebView or external URLs.
/// Uses floating + breathing animations to give a lively 3D feel.
/// Drop-in replacement for the Spline WebView until real 3D scenes are ready.
class SplineCharacterView extends StatefulWidget {
  // splineUrl kept for API compatibility — future use when real scenes are ready
  final String splineUrl;
  final double width;
  final double height;
  final String species;

  const SplineCharacterView({
    super.key,
    required this.splineUrl,
    this.width = 300,
    this.height = 340,
    this.species = 'cactus',
  });

  @override
  State<SplineCharacterView> createState() => _SplineCharacterViewState();
}

class _SplineCharacterViewState extends State<SplineCharacterView>
    with TickerProviderStateMixin {
  late final AnimationController _floatController;
  late final AnimationController _breatheController;
  late final AnimationController _shadowController;

  late final Animation<double> _floatAnimation;
  late final Animation<double> _breatheAnimation;
  late final Animation<double> _shadowAnimation;

  @override
  void initState() {
    super.initState();

    // Gentle floating up/down
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(begin: 0, end: -18).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    // Subtle breathing scale
    _breatheController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat(reverse: true);

    _breatheAnimation = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _breatheController, curve: Curves.easeInOut),
    );

    // Shadow grows/shrinks in sync with float
    _shadowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    _shadowAnimation = Tween<double>(begin: 1.0, end: 0.55).animate(
      CurvedAnimation(parent: _shadowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _floatController.dispose();
    _breatheController.dispose();
    _shadowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _floatAnimation,
          _breatheAnimation,
          _shadowAnimation,
        ]),
        builder: (_, __) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // ── Floating character ──────────────────────
              Transform.translate(
                offset: Offset(0, _floatAnimation.value),
                child: Transform.scale(
                  scale: _breatheAnimation.value,
                  child: _buildCharacter(widget.species),
                ),
              ),

              const SizedBox(height: 12),

              // ── Ground shadow ───────────────────────────
              Transform.scale(
                scaleX: _shadowAnimation.value,
                child: Container(
                  width: 90,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(50),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCharacter(String species) {
    switch (species) {
      case 'orchid':
        return _OrchidCharacter();
      case 'sansevieria':
        return _SansevieriaCharacter();
      case 'cactus':
      default:
        return _CactusCharacter();
    }
  }
}

// ── Cactus Character ─────────────────────────────────────────
class _CactusCharacter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      height: 200,
      child: CustomPaint(painter: _CactusPainter()),
    );
  }
}

class _CactusPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bodyPaint = Paint()..color = const Color(0xFF4CAF50);
    final darkPaint = Paint()..color = const Color(0xFF2E7D32);
    final potPaint = Paint()..color = const Color(0xFFD2691E);
    final potDarkPaint = Paint()..color = const Color(0xFF8B4513);
    final eyeWhite = Paint()..color = Colors.white;
    final eyePupil = Paint()..color = const Color(0xFF1B1B1F);
    final mouthPaint = Paint()
      ..color = const Color(0xFF1B1B1F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final spinePaint = Paint()
      ..color = const Color(0xFF81C784)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;

    // Pot
    final potRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(cx - 30, size.height - 55, 60, 45),
      topLeft: const Radius.circular(4),
      topRight: const Radius.circular(4),
      bottomLeft: const Radius.circular(10),
      bottomRight: const Radius.circular(10),
    );
    canvas.drawRRect(potRect, potPaint);
    // Pot rim
    canvas.drawRect(Rect.fromLTWH(cx - 34, size.height - 60, 68, 12), potDarkPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cx - 34, size.height - 60, 68, 12), const Radius.circular(4)),
      potDarkPaint,
    );

    // Main body
    final bodyRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(cx - 28, size.height - 165, 56, 110),
      topLeft: const Radius.circular(28),
      topRight: const Radius.circular(28),
      bottomLeft: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
    );
    canvas.drawRRect(bodyRect, bodyPaint);

    // Left arm
    final leftArm = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - 55, size.height - 140, 30, 14),
      const Radius.circular(7),
    );
    canvas.drawRRect(leftArm, bodyPaint);
    // Left arm top
    final leftArmTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - 55, size.height - 162, 14, 28),
      const Radius.circular(7),
    );
    canvas.drawRRect(leftArmTop, bodyPaint);

    // Right arm
    final rightArm = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx + 25, size.height - 125, 30, 14),
      const Radius.circular(7),
    );
    canvas.drawRRect(rightArm, bodyPaint);
    // Right arm top
    final rightArmTop = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx + 37, size.height - 148, 14, 28),
      const Radius.circular(7),
    );
    canvas.drawRRect(rightArmTop, bodyPaint);

    // Highlight stripe (3D depth)
    final highlightPaint = Paint()
      ..color = const Color(0xFF66BB6A).withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 10, size.height - 158, 12, 90),
        const Radius.circular(6),
      ),
      highlightPaint,
    );

    // Spines on body
    for (var i = 0; i < 5; i++) {
      final y = size.height - 155 + i * 22.0;
      canvas.drawLine(Offset(cx + 30, y), Offset(cx + 40, y - 8), spinePaint);
      canvas.drawLine(Offset(cx - 30, y + 4), Offset(cx - 42, y - 4), spinePaint);
    }

    // Eyes
    canvas.drawCircle(Offset(cx - 10, size.height - 130), 9, eyeWhite);
    canvas.drawCircle(Offset(cx + 10, size.height - 130), 9, eyeWhite);
    canvas.drawCircle(Offset(cx - 8, size.height - 129), 5, eyePupil);
    canvas.drawCircle(Offset(cx + 12, size.height - 129), 5, eyePupil);
    // Eye shine
    canvas.drawCircle(Offset(cx - 6, size.height - 132), 2, eyeWhite);
    canvas.drawCircle(Offset(cx + 14, size.height - 132), 2, eyeWhite);

    // Grumpy eyebrows
    final browPaint = Paint()
      ..color = darkPaint.color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(cx - 18, size.height - 143),
      Offset(cx - 2, size.height - 139),
      browPaint,
    );
    canvas.drawLine(
      Offset(cx + 2, size.height - 139),
      Offset(cx + 18, size.height - 143),
      browPaint,
    );

    // Grumpy mouth (flat line)
    final mouthPath = Path()
      ..moveTo(cx - 10, size.height - 113)
      ..lineTo(cx + 10, size.height - 113);
    canvas.drawPath(mouthPath, mouthPaint);
  }

  @override
  bool shouldRepaint(_CactusPainter oldDelegate) => false;
}

// ── Orchid Character ─────────────────────────────────────────
class _OrchidCharacter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      height: 210,
      child: CustomPaint(painter: _OrchidPainter()),
    );
  }
}

class _OrchidPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stemPaint = Paint()..color = const Color(0xFF66BB6A);
    final petalPaint = Paint()..color = const Color(0xFFE91E8C);
    final petalLightPaint = Paint()..color = const Color(0xFFF48FB1);
    final centerPaint = Paint()..color = const Color(0xFFFFEB3B);
    final potPaint = Paint()..color = const Color(0xFFCE93D8);
    final potDarkPaint = Paint()..color = const Color(0xFF9C27B0);
    final eyeWhite = Paint()..color = Colors.white;
    final eyePupil = Paint()..color = const Color(0xFF1B1B1F);

    final cx = size.width / 2;

    // Pot
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(cx - 28, size.height - 50, 56, 42),
        bottomLeft: const Radius.circular(10),
        bottomRight: const Radius.circular(10),
      ),
      potPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cx - 32, size.height - 56, 64, 12), const Radius.circular(4)),
      potDarkPaint,
    );

    // Stem
    final stemPath = Path()
      ..moveTo(cx, size.height - 56)
      ..quadraticBezierTo(cx - 20, size.height - 130, cx + 10, size.height - 170);
    canvas.drawPath(stemPath, Paint()
      ..color = stemPaint.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round);

    // Side leaf
    final leafPath = Path()
      ..moveTo(cx - 5, size.height - 100)
      ..quadraticBezierTo(cx - 50, size.height - 110, cx - 35, size.height - 130)
      ..quadraticBezierTo(cx - 20, size.height - 115, cx - 5, size.height - 100);
    canvas.drawPath(leafPath, Paint()..color = const Color(0xFF4CAF50));

    // Petals (5 petals around center)
    final flowerCx = cx + 10;
    final flowerCy = size.height - 172.0;
    for (var i = 0; i < 5; i++) {
      final angle = (i * 72.0) * math.pi / 180;
      final px = flowerCx + math.cos(angle) * 28;
      final py = flowerCy + math.sin(angle) * 28;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(px, py), width: 32, height: 20),
        i.isEven ? petalPaint : petalLightPaint,
      );
    }
    canvas.drawCircle(Offset(flowerCx, flowerCy), 16, petalLightPaint);
    canvas.drawCircle(Offset(flowerCx, flowerCy), 10, centerPaint);

    // Eyes on flower center
    canvas.drawCircle(Offset(flowerCx - 5, flowerCy - 2), 5, eyeWhite);
    canvas.drawCircle(Offset(flowerCx + 5, flowerCy - 2), 5, eyeWhite);
    canvas.drawCircle(Offset(flowerCx - 4, flowerCy - 1), 3, eyePupil);
    canvas.drawCircle(Offset(flowerCx + 6, flowerCy - 1), 3, eyePupil);
    // Smile
    canvas.drawArc(
      Rect.fromCenter(center: Offset(flowerCx, flowerCy + 2), width: 14, height: 8),
      0, math.pi, false,
      Paint()
        ..color = const Color(0xFF880E4F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_OrchidPainter oldDelegate) => false;
}

// ── Sansevieria Character ────────────────────────────────────
class _SansevieriaCharacter extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      height: 220,
      child: CustomPaint(painter: _SansevieriaPainter()),
    );
  }
}

class _SansevieriaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final leafPaint = Paint()..color = const Color(0xFF388E3C);
    final leafLightPaint = Paint()..color = const Color(0xFF66BB6A);
    final edgePaint = Paint()..color = const Color(0xFFFFEB3B);
    final potPaint = Paint()..color = const Color(0xFF795548);
    final potDarkPaint = Paint()..color = const Color(0xFF4E342E);
    final eyeWhite = Paint()..color = Colors.white;
    final eyePupil = Paint()..color = const Color(0xFF1B1B1F);
    final mouthPaint = Paint()
      ..color = const Color(0xFF1B1B1F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;
    final baseY = size.height - 50.0;

    // Pot
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(cx - 32, baseY, 64, 46),
        bottomLeft: const Radius.circular(12),
        bottomRight: const Radius.circular(12),
      ),
      potPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cx - 36, baseY - 6, 72, 14), const Radius.circular(5)),
      potDarkPaint,
    );

    // Helper to draw a sansevieria leaf
    void drawLeaf(double offsetX, double leafH, double tiltDeg, Color fill, Color light) {
      canvas.save();
      canvas.translate(cx + offsetX, baseY);
      canvas.rotate(tiltDeg * math.pi / 180);
      final path = Path()
        ..moveTo(-9, 0)
        ..quadraticBezierTo(-12, -leafH * 0.5, -4, -leafH)
        ..quadraticBezierTo(0, -leafH - 8, 4, -leafH)
        ..quadraticBezierTo(12, -leafH * 0.5, 9, 0)
        ..close();
      canvas.drawPath(path, Paint()..color = fill);
      // Center stripe
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-3, -leafH + 10, 6, leafH - 15), const Radius.circular(3)),
        Paint()..color = light,
      );
      // Yellow edge
      final edgeStrokePaint = Paint()
        ..color = edgePaint.color
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      // ignore: prefer_const_constructors
      canvas.drawLine(Offset(-9, 0), Offset(-4, -leafH), edgeStrokePaint);
      canvas.restore();
    }

    drawLeaf(-22, 145, -12, leafPaint.color, leafLightPaint.color);
    drawLeaf(22, 130, 12, leafPaint.color, leafLightPaint.color);
    drawLeaf(-8, 165, -3, leafLightPaint.color, const Color(0xFFA5D6A7));
    drawLeaf(8, 155, 5, leafLightPaint.color, const Color(0xFFA5D6A7));

    // Face on center leaf (tallest)
    final faceCy = baseY - 110.0;
    canvas.drawCircle(Offset(cx - 7, faceCy), 6, eyeWhite);
    canvas.drawCircle(Offset(cx + 7, faceCy), 6, eyeWhite);
    canvas.drawCircle(Offset(cx - 6, faceCy), 3.5, eyePupil);
    canvas.drawCircle(Offset(cx + 8, faceCy), 3.5, eyePupil);
    // Determined brow
    final browPaint = Paint()
      ..color = const Color(0xFF1B1B1F)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(cx - 13, faceCy - 10), Offset(cx - 2, faceCy - 8), browPaint);
    canvas.drawLine(Offset(cx + 2, faceCy - 8), Offset(cx + 13, faceCy - 10), browPaint);
    // Serious mouth
    canvas.drawLine(Offset(cx - 8, faceCy + 9), Offset(cx + 8, faceCy + 9), mouthPaint);
  }

  @override
  bool shouldRepaint(_SansevieriaPainter oldDelegate) => false;
}
