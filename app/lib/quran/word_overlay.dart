import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import 'reader_marker_colors.dart';

enum WordHighlight { start, end, mistake, repeated }

/// Printed ink is composited above these washes. Flowing text is the child, so
/// its letters and vowel signs are painted above them as well.
class QuranWordOverlay extends StatefulWidget {
  const QuranWordOverlay({
    super.key,
    this.style,
    this.start = false,
    this.end = false,
    this.count = 0,
    this.selected = false,
    this.animateOnMount = false,
    this.child,
  });
  final WordHighlight? style;
  final bool start, end, selected, animateOnMount;
  final int count;
  final Widget? child;

  @override
  State<QuranWordOverlay> createState() => _QuranWordOverlayState();
}

class _QuranWordOverlayState extends State<QuranWordOverlay>
    with SingleTickerProviderStateMixin {
  AnimationController? reveal;
  bool fresh = true;

  void revealChange() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    reveal ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    reveal!.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (fresh && widget.animateOnMount) revealChange();
    fresh = false;
    if (MediaQuery.disableAnimationsOf(context)) reveal?.value = 1;
  }

  @override
  void didUpdateWidget(QuranWordOverlay old) {
    super.didUpdateWidget(old);
    if (widget.style != old.style ||
        widget.start != old.start ||
        widget.end != old.end ||
        widget.count != old.count) {
      revealChange();
    }
  }

  @override
  void dispose() {
    reveal?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.start || widget.style == WordHighlight.start;
    final end = widget.end || widget.style == WordHighlight.end;
    final mistake =
        widget.style == WordHighlight.mistake ||
        widget.style == WordHighlight.repeated;
    final child = widget.child ?? const SizedBox.expand();
    if (!start && !end && !mistake && !widget.selected) return child;
    final colors = ReaderMarkerColors.of(context);
    final ink = CustomPaint(
      painter: QuranMarkerPainter(
        start: start,
        end: end,
        mistake: mistake,
        repeated: widget.style == WordHighlight.repeated,
        selected: widget.selected,
        startColor: colors.start,
        endColor: colors.end,
        mistakeColor: colors.mistake,
        progress: reveal ?? kAlwaysCompleteAnimation,
      ),
      child: child,
    );
    if (widget.count < 2) return ink;
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        ink,
        Positioned(
          top: -5,
          left: -2,
          child: IgnorePointer(
            child: Semantics(
              label: AppLocalizations.of(
                context,
              )!.lessonMarkCount(widget.count),
              child: ExcludeSemantics(
                child: Text(
                  '×${widget.count}',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: 8,
                    height: 1,
                    color: context.colors.ink2,
                    fontWeight: FontWeight.w700,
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

/// A broad brush with a slightly angled landing and a lighter pigment edge.
/// Start and end use different slopes; mistakes stay on a lower baseline.
class QuranMarkerPainter extends CustomPainter {
  QuranMarkerPainter({
    required this.start,
    required this.end,
    required this.mistake,
    required this.repeated,
    required this.selected,
    required this.startColor,
    required this.endColor,
    required this.mistakeColor,
    required this.progress,
  }) : super(repaint: progress);
  final bool start, end, mistake, repeated, selected;
  final Color startColor, endColor, mistakeColor;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = size.width, h = size.height;
    canvas.save();
    final fraction = Curves.easeOutCubic.transform(progress.value);
    if (fraction < 1) {
      canvas.clipRect(Rect.fromLTRB(w * (1 - fraction), 0, w, h));
    }
    // Each shape is a filled ink wash with no border. Slight cap irregularities
    // are deterministic so a stationary page never crawls on repaint.
    void stroke(
      double left,
      double right,
      double top,
      double bottom,
      Color color,
      double opacity, {
      bool rising = false,
    }) {
      final width = right - left, height = bottom - top;
      final cap = math.min(width * .12, height * .32);
      final slope = height * (rising ? -.09 : .08);
      final path = Path()
        ..moveTo(left + cap, top + height * .12)
        ..quadraticBezierTo(
          left + width * .45,
          top - height * .04,
          right - cap * .5,
          top + slope,
        )
        ..quadraticBezierTo(
          right,
          top + slope,
          right,
          top + height * .23 + slope,
        )
        ..lineTo(right - cap * .55, bottom - height * .13 + slope)
        ..quadraticBezierTo(
          right - cap * .65,
          bottom + slope,
          right - cap * 1.3,
          bottom + slope,
        )
        ..quadraticBezierTo(
          left + width * .47,
          bottom - height * .07,
          left + cap * .35,
          bottom,
        )
        ..quadraticBezierTo(left, bottom, left, bottom - height * .15)
        ..close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: opacity));
    }

    if (selected && !start && !end) {
      stroke(0, w, h * .37, h * .77, startColor, .24);
    }
    if (start) {
      stroke(
        end ? w * .47 : 0,
        w,
        h * .32,
        h * .80,
        startColor,
        .55,
        rising: true,
      );
    }
    if (end) stroke(0, start ? w * .50 : w, h * .41, h * .84, endColor, .39);
    if (mistake) {
      stroke(
        w * .06,
        w * .95,
        h * .70,
        h * .92,
        mistakeColor,
        .43,
        rising: true,
      );
      if (repeated) {
        stroke(w * .14, w * .89, h * .90, h * .98, mistakeColor, .61);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(QuranMarkerPainter old) =>
      old.start != start ||
      old.end != end ||
      old.selected != selected ||
      old.mistake != mistake ||
      old.repeated != repeated ||
      old.startColor != startColor ||
      old.endColor != endColor ||
      old.mistakeColor != mistakeColor ||
      old.progress != progress;
}
