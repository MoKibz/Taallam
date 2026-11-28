import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';

/// The video leaves the tree immediately. Only the incoming surface animates.
class TeacherCameraTile extends StatelessWidget {
  const TeacherCameraTile({super.key, required this.video, required this.wide});
  final Widget? video;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final child =
        video ??
        Semantics(
          label: AppLocalizations.of(context)!.lessonCameraOff,
          image: true,
          child: Center(
            child: Icon(
              LucideIcons.videoOff,
              size: wide ? 36 : 24,
              color: context.colors.callForeground,
            ),
          ),
        );
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(video != null),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      tween: Tween(begin: 0, end: 1),
      builder: (context, progress, surface) => CustomPaint(
        foregroundPainter: progress >= 1
            ? null
            : _CameraMotion(
                phase: video == null ? 1 - progress : progress,
                color: context.colors.callForeground,
              ),
        child: Opacity(opacity: 0.15 + 0.85 * progress, child: surface),
      ),
      child: child,
    );
  }
}

class _CameraMotion extends CustomPainter {
  const _CameraMotion({required this.phase, required this.color});
  final double phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = math.min(size.shortestSide * 0.34, 34.0);
    final brush = Paint();
    for (var i = 0; i < 8; i++) {
      final t = (phase * 1.45 - i * 0.055).clamp(0.0, 1.0);
      final alpha = math.sin(math.pi * t);
      if (alpha < 0.01) continue;
      brush.color = color.withValues(alpha: alpha * 0.9);
      final x = centre.dx + radius * (0.23 + t * 1.55);
      final y =
          centre.dy + radius * (0.32 - 0.7 * math.sin(math.pi * t) - 0.5 * t);
      canvas.drawCircle(Offset(x, y), 1.1 + alpha, brush);
    }
  }

  @override
  bool shouldRepaint(_CameraMotion oldDelegate) =>
      phase != oldDelegate.phase || color != oldDelegate.color;
}
