import 'package:flutter/material.dart';

/// Animated water level progress bar with gradient fill and bounce feedback.
class WaterLevelBar extends StatelessWidget {
  final int level; // 0–100
  final double height;

  const WaterLevelBar({
    super.key,
    required this.level,
    this.height = 28,
  });

  Color _barColor(int lvl) {
    if (lvl >= 70) return const Color(0xFF42A5F5); // Blue — healthy
    if (lvl >= 40) return const Color(0xFFFFCA28); // Yellow — okay
    return const Color(0xFFEF5350);                  // Red — thirsty!
  }

  String _statusEmoji(int lvl) {
    if (lvl >= 90) return '\ud83d\udca6'; // 💦
    if (lvl >= 70) return '\ud83d\udca7'; // 💧
    if (lvl >= 40) return '\ud83e\udd28'; // 🤨
    if (lvl >= 20) return '\ud83e\udd75'; // 🥵
    return '\ud83c\udfdc\ufe0f';          // 🏜️
  }

  @override
  Widget build(BuildContext context) {
    final clampedLevel = level.clamp(0, 100);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_statusEmoji(clampedLevel)} Water Level',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1B1B1F),
                ),
              ),
              Text(
                '$clampedLevel%',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _barColor(clampedLevel),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Progress bar
          Container(
            height: height,
            decoration: BoxDecoration(
              color: const Color(0xFFE0E0E0).withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(height / 2),
            ),
            child: Stack(
              children: [
                AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  widthFactor: clampedLevel / 100,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _barColor(clampedLevel).withValues(alpha: 0.7),
                          _barColor(clampedLevel),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(height / 2),
                      boxShadow: [
                        BoxShadow(
                          color: _barColor(clampedLevel).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
