import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/student_home.dart' show IdleLesson;
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../lesson/lesson_launcher.dart';
import '../models/models.dart';
import '../profile/profile_labels.dart';
import 'sent_update.dart';
import 'update_store.dart';

class ParentHome extends StatefulWidget {
  const ParentHome({
    super.key,
    required this.student,
    this.updatesOnly = false,
  });
  final bool updatesOnly;
  final Student student;
  @override
  State<ParentHome> createState() => _ParentHomeState();
}

class _ParentHomeState extends State<ParentHome> {
  final db = Supabase.instance.client;
  late final sessions = db
      .from('sessions')
      .stream(primaryKey: ['id'])
      .eq('student_id', widget.student.id)
      .map((rows) {
        final completed =
            rows
                .map(LessonSession.fromJson)
                .where((s) => s.endedAt != null)
                .toList()
              ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
        return completed.take(6).toList().reversed.toList();
      });
  late final updates = FamilyUpdateStore(db).messages(widget.student.id).map((
    rows,
  ) {
    final approved =
        rows
            .map((r) => r.message)
            .where((m) => m.status == MessageStatus.sent && m.sentAt != null)
            .toList()
          ..sort((a, b) => b.sentAt!.compareTo(a.sentAt!));
    return approved;
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final label = Theme.of(
      context,
    ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.updatesOnly) ...[
          IncomingLessonBanner(
            studentId: widget.student.id,
            role: UserRole.parent,
            idle: IdleLesson(studentId: widget.student.id, featured: true),
          ),
          const SizedBox(height: MadrasaSpace.xl),
          Card(
            margin: EdgeInsets.zero,
            color: context.colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: context.colors.line),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.homeLastSix, style: label),
                  const SizedBox(height: MadrasaSpace.lg),
                  StreamBuilder<List<LessonSession>>(
                    stream: sessions,
                    builder: (context, snap) {
                      if (snap.hasError) return Text(l.unavailable);
                      if (!snap.hasData) return const LinearProgressIndicator();
                      return LessonDays(lessons: snap.requireData);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: MadrasaSpace.xl),
          Text(l.familyLatest, style: label),
        ],
        const SizedBox(height: MadrasaSpace.sm),
        Card(
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: context.colors.line),
          ),
          child: Padding(
            padding: const EdgeInsets.all(MadrasaSpace.lg),
            child: StreamBuilder<List<ParentMessage>>(
              stream: updates,
              builder: (context, snap) {
                if (snap.hasError) return Text(l.unavailable);
                if (snap.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator();
                }
                final messages = snap.data ?? [];
                if (messages.isEmpty) return Text(l.familyNoSent);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final message
                        in widget.updatesOnly ? messages : messages.take(1))
                      Padding(
                        padding: const EdgeInsets.only(bottom: MadrasaSpace.sm),
                        child: SentUpdate(
                          key: ValueKey(message.id),
                          message: message,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class LessonDays extends StatelessWidget {
  const LessonDays({super.key, required this.lessons});
  final List<LessonSession> lessons;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (lessons.isEmpty) {
      return Text(
        l.homeNoLessons,
        style: TextStyle(color: context.colors.ink2),
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        // Keep the six day columns on one line at standard phone text sizes.
        final gap = box.maxWidth >= 360 ? MadrasaSpace.sm : MadrasaSpace.xs;
        final width = ((box.maxWidth - 5 * gap) / 6)
            .clamp(40.0, 60.0)
            .toDouble();
        return Wrap(
          spacing: gap,
          runSpacing: MadrasaSpace.sm,
          children: [
            for (final lesson in lessons)
              Builder(
                builder: (context) {
                  final date = lesson.startedAt.toLocal();
                  final inPerson = lesson.mode == LessonMode.inPerson;
                  final late = lesson.attendance == Attendance.late;
                  final absent = lesson.attendance == Attendance.absent;
                  final tint = absent
                      ? context.colors.mark
                      : late
                      ? context.colors.second
                      : context.colors.accent;
                  final title =
                      '${localDay(context, date)} · ${inPerson ? l.inPerson : l.onlineLesson} · ${attendanceLabel(l, lesson.attendance)}';
                  return Tooltip(
                    message: title,
                    child: Semantics(
                      label: title,
                      excludeSemantics: true,
                      child: SizedBox(
                        width: width,
                        child: Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: absent
                                    ? tint.withValues(alpha: .12)
                                    : late
                                    ? context.colors.secondSoft
                                    : context.colors.accentSoft,
                                borderRadius: BorderRadius.circular(
                                  inPerson ? 14 : 22,
                                ),
                              ),
                              child: Icon(
                                inPerson
                                    ? LucideIcons.mosque
                                    : LucideIcons.phone,
                                color: tint,
                                size: 21,
                              ),
                            ),
                            const SizedBox(height: MadrasaSpace.xs),
                            Text(
                              DateFormat.E(l.localeName).format(date),
                              style: Theme.of(context).textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
