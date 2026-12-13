import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.isDark,
    required this.onHistory,
    required this.onToggleTheme,
    required this.onSettings,
  });

  final bool isDark;
  final VoidCallback onHistory;
  final VoidCallback onToggleTheme;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget action(IconData icon, String label, VoidCallback onPressed) =>
        IconButton(
          icon: Icon(icon, size: 22),
          color: colors.expressionText,
          tooltip: label,
          onPressed: onPressed,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        );

    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: 'Alannah. Long press for settings',
              excludeSemantics: true,
              onLongPress: onSettings,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onLongPress: onSettings,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  child: Text(
                    'ALANNAH',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2.5,
                      color: colors.muted,
                    ),
                  ),
                ),
              ),
            ),
            const Spacer(),
            action(Icons.history, 'History', onHistory),
            action(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              isDark ? 'Switch to light theme' : 'Switch to dark theme',
              onToggleTheme,
            ),
            action(Icons.tune, 'Settings', onSettings),
          ],
        ),
      ),
    );
  }
}
