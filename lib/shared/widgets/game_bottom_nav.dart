import 'package:flutter/material.dart';

import '../../core/routing/app_router.dart';

class GameBottomNav extends StatelessWidget {
  final String currentRoute;

  const GameBottomNav({
    super.key,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      _NavItem(route: AppRouter.onboarding, icon: Icons.camera_alt_rounded, label: 'Scan'),
      _NavItem(route: AppRouter.greenhouse, icon: Icons.local_florist_rounded, label: 'Garden'),
      _NavItem(route: AppRouter.logs, icon: Icons.receipt_long_rounded, label: 'Logs'),
    ];

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: items.map((item) {
            final selected = item.route == currentRoute;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  if (selected) return;
                  Navigator.pushReplacementNamed(context, item.route);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF4CAF50)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        size: 21,
                        color: selected ? Colors.white : const Color(0xFF2E7D32),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: selected ? Colors.white : const Color(0xFF2E7D32),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _NavItem {
  final String route;
  final IconData icon;
  final String label;

  const _NavItem({
    required this.route,
    required this.icon,
    required this.label,
  });
}
