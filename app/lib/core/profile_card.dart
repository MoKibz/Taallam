import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'theme.dart';

/// An illuminated margin for the account holder's portrait and name.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.name,
    required this.avatar,
    this.detail,
  });
  final String name;
  final String? detail;
  final Widget avatar;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, box) {
        final cornerSpace = box.maxWidth < 300 ? 28.0 : 58.0;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.second.withValues(alpha: .45)),
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [
                c.surface,
                Color.alphaBlend(
                  c.secondSoft.withValues(alpha: .77),
                  c.surface,
                ),
              ],
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: CustomPaint(
              painter: _Illumination(c.second, Directionality.of(context)),
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  18,
                  16,
                  cornerSpace,
                  16,
                ),
                child: Row(
                  children: [
                    avatar,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: c.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          if (detail != null)
                            Text(
                              detail!,
                              style: Theme.of(
                                context,
                              ).textTheme.bodyMedium?.copyWith(color: c.ink2),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Illumination extends CustomPainter {
  const _Illumination(this.gold, this.direction);
  final Color gold;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7
      ..color = gold.withValues(alpha: .44);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(5),
        const Radius.circular(13),
      ),
      frame,
    );
    canvas.save();
    if (direction == TextDirection.ltr) {
      canvas.translate(size.width, 0);
      canvas.scale(-1.0, 1.0);
    }
    final scale = math.min(size.height / 90, size.width < 300 ? .43 : .78);
    canvas.scale(scale);
    final vine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = gold.withValues(alpha: .60);
    final leaf = Paint()..color = gold.withValues(alpha: .23);
    canvas.drawPath(
      Path()
        ..moveTo(5, 88)
        ..cubicTo(16, 70, 5, 46, 25, 26)
        ..cubicTo(42, 10, 68, 16, 83, 6),
      vine,
    );
    void frond(double x, double y, double angle, double length) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      final shape = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(length * .22, -length * .40, length, 0)
        ..quadraticBezierTo(length * .47, length * .44, 0, 0)
        ..close();
      canvas.drawPath(shape, leaf);
      canvas.drawPath(shape, vine);
      canvas.restore();
    }

    frond(12, 66, -.87, 19);
    frond(13, 52, -1.95, 14);
    frond(20, 34, -.32, 19);
    frond(33, 21, -1.18, 17);
    frond(48, 16, .16, 14);
    frond(62, 14, -.69, 13);
    for (final (centre, r) in [
      (const Offset(40, 44), 8.0),
      (const Offset(65, 29), 4.2),
      (const Offset(23, 73), 3.2),
    ]) {
      final star = Path();
      for (var i = 0; i < 16; i++) {
        final a = math.pi * i / 8, d = i.isEven ? r : r * .48;
        final x = centre.dx + math.cos(a) * d, y = centre.dy + math.sin(a) * d;
        if (i == 0) {
          star.moveTo(x, y);
        } else {
          star.lineTo(x, y);
        }
      }
      star.close();
      canvas.drawPath(star, leaf);
      canvas.drawPath(star, vine);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Illumination old) =>
      old.gold != gold || old.direction != direction;
}
