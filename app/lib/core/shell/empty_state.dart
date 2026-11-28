import 'package:flutter/material.dart';

import '../theme.dart';

/// Centred icon, short headline and one muted line for an empty list.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.padding = const EdgeInsets.symmetric(
      vertical: MadrasaSpace.xl,
      horizontal: MadrasaSpace.lg,
    ),
  });
  final IconData icon;
  final String title;
  final String? message;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: padding,
      child: MergeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: c.surface2,
                borderRadius: BorderRadius.circular(MadrasaRadius.card),
              ),
              child: ExcludeSemantics(
                child: Icon(icon, color: c.ink2, size: 22),
              ),
            ),
            const SizedBox(height: MadrasaSpace.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (message != null) ...[
              const SizedBox(height: MadrasaSpace.xs),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: c.ink2),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
