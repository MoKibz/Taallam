import 'package:flutter/material.dart';

import '../theme.dart';
import 'motion.dart';

/// A sidebar destination; the selected one uses the same pill as the phone bar.
class RailItem extends StatelessWidget {
  const RailItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count = 0,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final duration = shellMotion(context);
    final tint = selected ? c.onAccent : c.ink2;
    final text = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontSize: MadrasaType.small + 1);
    return Semantics(
      button: true,
      selected: selected,
      label: count > 0 ? '$label $count' : label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        customBorder: shellCapsule,
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: MadrasaMotion.standardCurve,
          height: MadrasaSpace.tap,
          padding: const EdgeInsets.symmetric(horizontal: MadrasaSpace.md),
          decoration: ShapeDecoration(
            color: selected ? c.accent : Colors.transparent,
            shape: shellCapsule,
          ),
          child: AnimatedDefaultTextStyle(
            duration: duration,
            style: text!.copyWith(color: selected ? c.onAccent : c.ink),
            child: Row(
              children: [
                Icon(icon, size: 20, color: tint),
                const SizedBox(width: MadrasaSpace.md),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (count > 0)
                  Text(
                    '$count',
                    style: const TextStyle(fontFeatures: MadrasaType.figures),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
