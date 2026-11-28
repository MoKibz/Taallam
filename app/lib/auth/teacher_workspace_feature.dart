import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/avatars.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';

/// The next or active lesson, with the same actions at every window size.
class TeacherLessonFeature extends StatelessWidget {
  const TeacherLessonFeature({
    super.key,
    required this.pupil,
    required this.task,
    required this.active,
    required this.onPupil,
    required this.onCall,
    required this.onInPerson,
    this.appointment,
  });

  final Student pupil;
  final String task;
  final String? appointment;
  final bool active;
  final VoidCallback onPupil, onCall, onInPerson;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(28);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: radius,
        border: Border.all(color: colors.accent.withValues(alpha: .13)),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            PositionedDirectional(
              end: 0,
              top: 0,
              bottom: 0,
              width: MediaQuery.sizeOf(context).width >= 840 ? 176 : 108,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _LessonRibbon(
                    accent: colors.accent,
                    brass: colors.second,
                    rtl: Directionality.of(context) == TextDirection.rtl,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            shape: const StadiumBorder(),
                            color: colors.surface.withValues(alpha: .76),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  active
                                      ? LucideIcons.audioLines
                                      : LucideIcons.calendarClock,
                                  size: 14,
                                  color: colors.accent,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    active ? l.lessonActive : l.twUpNext,
                                    style: text.labelMedium?.copyWith(
                                      color: colors.ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: onPupil,
                        tooltip: pupil.fullName,
                        icon: PupilAvatar(student: pupil, size: 38),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: InkWell(
                      onTap: onPupil,
                      borderRadius: BorderRadius.circular(8),
                      child: Text(
                        pupil.fullName,
                        style: text.displaySmall?.copyWith(
                          color: colors.ink,
                          fontFamily: 'Georgia',
                          fontFamilyFallback: const ['serif'],
                          fontStyle: FontStyle.italic,
                          fontSize: 44,
                          height: 1.07,
                          letterSpacing: -1.25,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    task,
                    style: text.titleMedium?.copyWith(color: colors.ink),
                  ),
                  if (appointment != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      appointment!,
                      style: text.bodySmall?.copyWith(color: colors.ink2),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: onCall,
                        style: FilledButton.styleFrom(
                          shape: const StadiumBorder(),
                          backgroundColor: colors.accent,
                          foregroundColor: colors.onAccent,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                        ),
                        icon: Icon(
                          active ? LucideIcons.bookOpen : LucideIcons.phone,
                          size: 17,
                        ),
                        label: Text(active ? l.lessonReturn : l.lessonCall),
                      ),
                      if (!active)
                        OutlinedButton.icon(
                          onPressed: onInPerson,
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                            backgroundColor: colors.surface.withValues(
                              alpha: .85,
                            ),
                            foregroundColor: colors.ink,
                            side: BorderSide(color: colors.line),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          icon: const Icon(LucideIcons.mosque, size: 17),
                          label: Text(l.lessonInPerson),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A folded band at the outer edge of the card. Its open centre leaves the
/// passage and primary action clear, including with large text or RTL layout.
class _LessonRibbon extends CustomPainter {
  const _LessonRibbon({
    required this.accent,
    required this.brass,
    required this.rtl,
  });
  final Color accent, brass;
  final bool rtl;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    canvas.scale(size.width / 120, size.height / 220);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var line = 0; line < 26; line++) {
      final phase = line / 25;
      final fold = 31 * phase;
      paint.color = Color.lerp(accent, brass, phase)!.withValues(alpha: .65);
      canvas.drawPath(
        Path()
          ..moveTo(130, 18 + fold)
          ..cubicTo(
            75 + fold * .40,
            14 + fold,
            56 - fold,
            105,
            58 - fold * .75,
            123 + fold * .5,
          )
          ..cubicTo(
            61 - fold * .55,
            160 + fold * .45,
            106 + fold * .45,
            87 - fold,
            101 + fold * .12,
            107 - fold * .40,
          )
          ..cubicTo(
            99 - fold * .35,
            137 - fold * .15,
            73 - fold,
            175 + fold * .45,
            129,
            158 + fold,
          ),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LessonRibbon old) =>
      old.accent != accent || old.brass != brass || old.rtl != rtl;
}
