import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// The task and next lesson share a distinctive folded-paper motif.
class FamilyFeatureCard extends StatelessWidget {
  const FamilyFeatureCard({
    super.key,
    required this.label,
    required this.title,
    required this.icon,
    this.detail,
    this.actions,
    this.warm = false,
  });
  final String label, title;
  final String? detail;
  final IconData icon;
  final Widget? actions;
  final bool warm;

  @override
  Widget build(BuildContext context) {
    final palette = context.colors;
    final type = Theme.of(context).textTheme;
    final background = warm ? palette.secondSoft : palette.accentSoft;
    final ink = warm ? palette.second : palette.accent;
    return Material(
      color: background,
      borderRadius: const BorderRadiusDirectional.only(
        topStart: Radius.circular(28),
        topEnd: Radius.circular(38),
        bottomStart: Radius.circular(12),
        bottomEnd: Radius.circular(28),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          PositionedDirectional(
            top: 0,
            end: 0,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: CustomPaint(
                  size: const Size(136, 96),
                  painter: _PaperFold(ink, Directionality.of(context)),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 76),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: const StadiumBorder(),
                        color: palette.surface.withValues(alpha: .8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon, size: 16, color: ink),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                label,
                                style: type.labelMedium?.copyWith(
                                  color: palette.ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 23),
                Text(
                  title,
                  style: type.headlineLarge?.copyWith(
                    fontFamily: 'serif',
                    fontStyle: FontStyle.italic,
                    fontSize: 38,
                    height: 1.12,
                    color: palette.ink,
                  ),
                ),
                if (detail case final subtitle? when subtitle.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Text(
                    subtitle,
                    style: type.bodyLarge?.copyWith(color: palette.ink2),
                  ),
                ],
                if (actions != null) ...[const SizedBox(height: 20), actions!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaperFold extends CustomPainter {
  const _PaperFold(this.ink, this.direction);
  final Color ink;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (direction == TextDirection.rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    // Parallel curves follow one fold, broadening towards the edge of the card.
    final stroke = Paint()..style = PaintingStyle.stroke;
    for (var i = 0; i < 19; i++) {
      final t = i / 18;
      final lift = math.sin(t * math.pi) * 12;
      final path = Path()
        ..moveTo(3 + t * 32, -2)
        ..cubicTo(
          16 + t * 24,
          68 - lift,
          64 - t * 6,
          70 + lift,
          84 + t * 4,
          39 + t * 12,
        )
        ..cubicTo(107, 7 + t * 6, 114 + t * 6, 13 + t * 10, 142, 23 + t * 34);
      stroke
        ..color = ink.withValues(alpha: .19 + t * .24)
        ..strokeWidth = 1.35;
      canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(_PaperFold old) =>
      ink != old.ink || direction != old.direction;
}
