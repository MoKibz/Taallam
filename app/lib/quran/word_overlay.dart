import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../l10n/app_localizations.dart';

enum WordHighlight { start, end, mistake, repeated }

/// Marks can share a word with either or both reading boundaries.
class QuranWordOverlay extends StatelessWidget {
  const QuranWordOverlay({
    super.key,
    this.style,
    this.start = false,
    this.end = false,
    this.count = 0,
    this.selected = false,
    this.child,
  });
  final WordHighlight? style;
  final bool start, end, selected;
  final int count;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final mark =
        style == WordHighlight.mistake || style == WordHighlight.repeated;
    final right = start || style == WordHighlight.start;
    final left = end || style == WordHighlight.end;
    Widget word = child ?? const SizedBox.expand();
    if (mark || selected) {
      final color = mark ? colors.mark : colors.accent;
      word = DecoratedBox(
        decoration: BoxDecoration(
          color: mark ? null : color.withValues(alpha: .08),
          border: Border.all(
            color: color,
            width: style == WordHighlight.repeated ? 3 : 1.8,
          ),
          borderRadius: BorderRadius.circular(MadrasaRadius.small),
        ),
        child: word,
      );
    }
    if (right || left) {
      word = CustomPaint(
        painter: _BoundaryBrackets(
          right: right,
          left: left,
          startColor: colors.accent,
          endColor: colors.second,
        ),
        child: word,
      );
    }
    if (count < 2) return word;
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        word,
        Positioned(
          top: -4,
          left: -3,
          child: IgnorePointer(
            child: Semantics(
              label: AppLocalizations.of(context)!.lessonMarkCount(count),
              child: ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.mark,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 1,
                    ),
                    child: Text(
                      '$count',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 9,
                        height: 1,
                        fontWeight: FontWeight.bold,
                        color: colors.onAccent,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// A short inward return at each end identifies the reading direction even
// without colour. The soft fill fades before the middle of a wide word.
class _BoundaryBrackets extends CustomPainter {
  const _BoundaryBrackets({
    required this.right,
    required this.left,
    required this.startColor,
    required this.endColor,
  });
  final bool right, left;
  final Color startColor, endColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 2 || size.height < 2) return;
    void edge(bool rightSide, Color color) {
      canvas.save();
      if (rightSide) {
        canvas.translate(size.width, 0);
        canvas.scale(-1, 1);
      }
      final reach = math.min(10.0, size.width * .36);
      final radius = math.min(reach * .65, size.height * .3);
      final r = Rect.fromLTWH(
        0,
        0,
        math.min(size.width * .6, 26.0),
        size.height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(radius)),
        Paint()
          ..shader = LinearGradient(
            colors: [color.withValues(alpha: .25), color.withValues(alpha: 0)],
          ).createShader(r),
      );
      final top = math.min(1.2, size.height / 4);
      final bottom = size.height - top;
      final path = Path()
        ..moveTo(top + reach, top)
        ..lineTo(top + radius, top)
        ..quadraticBezierTo(top, top, top, top + radius)
        ..lineTo(top, bottom - radius)
        ..quadraticBezierTo(top, bottom, top + radius, bottom)
        ..lineTo(top + reach, bottom);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = top * 2
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
      canvas.restore();
    }

    if (right) edge(true, startColor);
    if (left) edge(false, endColor);
  }

  @override
  bool shouldRepaint(_BoundaryBrackets old) =>
      old.right != right ||
      old.left != left ||
      old.startColor != startColor ||
      old.endColor != endColor;
}
