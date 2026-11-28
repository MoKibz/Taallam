import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';

/// The video leaves the tree immediately. Only the incoming surface animates.
class TeacherCameraTile extends StatefulWidget {
  const TeacherCameraTile({super.key, required this.video, required this.wide});
  final Widget? video;
  final bool wide;

  @override
  State<TeacherCameraTile> createState() => _TeacherCameraTileState();
}

class _TeacherCameraTileState extends State<TeacherCameraTile>
    with SingleTickerProviderStateMixin {
  late final motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    value: widget.video == null ? 0 : 1,
  );

  @override
  void didUpdateWidget(TeacherCameraTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.video == null) == (widget.video == null)) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      motion.value = widget.video == null ? 0 : 1;
    } else if (widget.video == null) {
      motion.reverse();
    } else {
      motion.forward();
    }
  }

  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  Widget offIcon(BuildContext context) => Semantics(
    image: true,
    label: AppLocalizations.of(context)!.lessonCameraOff,
    child: Center(
      child: Icon(
        LucideIcons.videoOff,
        size: widget.wide ? 36 : 24,
        color: context.colors.callForeground,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final video = widget.video;
    if (MediaQuery.disableAnimationsOf(context)) {
      return video ?? offIcon(context);
    }
    return AnimatedBuilder(
      animation: motion,
      child: video,
      builder: (context, live) {
        final phase = Curves.easeInOutCubic.transform(motion.value);
        if (phase == 0 && live == null) return offIcon(context);
        if (phase == 1 && live != null) return live;
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (live == null) offIcon(context),
              ClipPath(
                clipper: _CameraEdge(phase),
                child:
                    live ??
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            colors.callBackground,
                            Color.alphaBlend(
                              colors.callForeground.withValues(alpha: .18),
                              colors.callBackground,
                            ),
                          ],
                        ),
                      ),
                    ),
              ),
              IgnorePointer(
                child: CustomPaint(
                  painter: _Dust(phase, colors.callForeground),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// A diagonal edge travels to the physical right on mute and retraces on resume.
double _edge(Size size, double y, double phase) =>
    size.width *
    (1.15 - phase * 1.3 - .30 * (y / math.max(size.height, 1) - .5));

class _CameraEdge extends CustomClipper<Path> {
  const _CameraEdge(this.phase);
  final double phase;
  @override
  Path getClip(Size size) => Path()
    ..moveTo(_edge(size, 0, phase), 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(_edge(size, size.height, phase), size.height)
    ..close();
  @override
  bool shouldReclip(_CameraEdge old) => old.phase != phase;
}

class _Dust extends CustomPainter {
  const _Dust(this.phase, this.color);
  final double phase;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final intensity = math.sin(math.pi * phase);
    final brush = Paint();
    for (var i = 0; i < 65; i++) {
      final seed = (i * .618034) % 1;
      final y =
          size.height * ((i + .5) / 65) -
          math.sin(seed * 6 + phase * 5) * 4 * intensity;
      final x =
          _edge(size, y, phase) -
          seed * math.min(60, size.width * .24) * intensity;
      brush.color = color.withValues(
        alpha: intensity * (.12 + .65 * (1 - seed)),
      );
      canvas.drawCircle(Offset(x, y), .6 + (1 - seed) * 1.2, brush);
    }
  }

  @override
  bool shouldRepaint(_Dust old) => old.phase != phase || old.color != color;
}
