import 'package:flutter/material.dart';

import '../theme.dart';

/// The round add button for a screen's single add action.
class ShellFab extends StatelessWidget {
  const ShellFab({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FloatingActionButton(
      tooltip: tooltip,
      onPressed: onPressed,
      backgroundColor: c.accent,
      foregroundColor: c.onAccent,
      elevation: 2,
      focusElevation: 2,
      hoverElevation: 3,
      highlightElevation: 2,
      shape: const CircleBorder(),
      child: Icon(icon),
    );
  }
}
