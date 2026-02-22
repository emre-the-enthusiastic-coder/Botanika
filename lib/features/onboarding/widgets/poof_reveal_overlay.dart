import 'package:flutter/material.dart';

/// Big POOF! confetti-style reveal screen shown after successful scan.
/// Displays for ~1.5 seconds then auto-completes.
class PoofRevealOverlay extends StatefulWidget {
  final String speciesName;
  final VoidCallback onComplete;

  const PoofRevealOverlay({
    super.key,
    required this.speciesName,
    required this.onComplete,
  });

  @override
  State<PoofRevealOverlay> createState() => _PoofRevealOverlayState();
}

class _PoofRevealOverlayState extends State<PoofRevealOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.4), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.4, end: 1.0), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
      ),
    );

    _controller.forward().then((_) {
      Future.delayed(const Duration(milliseconds: 300), widget.onComplete);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _speciesEmoji(String species) {
    switch (species) {
      case 'cactus':
        return '🌵';
      case 'orchid':
        return '🌸';
      case 'sansevieria':
        return '🌿';
      default:
        return '🌱';
    }
  }

  String _speciesLabel(String species) {
    switch (species) {
      case 'cactus':
        return 'Cactus Detected!';
      case 'orchid':
        return 'Orchid Detected!';
      case 'sansevieria':
        return 'Sansevieria Detected!';
      default:
        return 'Mystery Seed!';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.6),
      child: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (_, __) {
            return Opacity(
              opacity: _fadeAnimation.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Big emoji burst
                    Text(
                      _speciesEmoji(widget.speciesName),
                      style: const TextStyle(fontSize: 100),
                    ),
                    const SizedBox(height: 16),

                    // POOF text
                    const Text(
                      'POOF! 💥',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Species label
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _speciesLabel(widget.speciesName),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
