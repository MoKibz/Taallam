import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/side_notice.dart';
import '../l10n/app_localizations.dart';
import '../l10n/wrap_strings.dart';
import '../models/models.dart';

LessonSession? currentLessonHomework(List<LessonSession> lessons) {
  final assignments =
      lessons
          .where((s) => s.endedAt != null && s.homeworkInstruction != null)
          .toList()
        ..sort((a, b) => b.endedAt!.compareTo(a.endedAt!));
  final latest = assignments.firstOrNull;
  return latest?.homeworkCompletedAt == null ? latest : null;
}

class PupilLessonHomework extends StatefulWidget {
  const PupilLessonHomework({super.key, required this.studentId});
  final String studentId;
  @override
  State<PupilLessonHomework> createState() => _HomeworkState();
}

class _HomeworkState extends State<PupilLessonHomework> {
  final db = Supabase.instance.client;
  late final homework = db
      .from('sessions')
      .stream(primaryKey: ['id'])
      .eq('student_id', widget.studentId)
      .map(
        (rows) =>
            currentLessonHomework(rows.map(LessonSession.fromJson).toList()),
      );
  bool saving = false;
  Future<void> done(String id) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await db.rpc('complete_lesson_homework', params: {'p_session': id});
    } catch (_) {
      if (mounted) {
        showSideNotice(context, AppLocalizations.of(context)!.failedAction);
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<LessonSession?>(
    stream: homework,
    builder: (context, snap) {
      if (snap.hasError) return Text(AppLocalizations.of(context)!.unavailable);
      final task = snap.data;
      if (task == null) return const SizedBox.shrink();
      return Card(
        child: ListTile(
          title: Text(WrapStrings.of(context).instruction),
          subtitle: Text(task.homeworkInstruction!),
          trailing: TextButton(
            onPressed: saving ? null : () => done(task.id),
            child: Text(AppLocalizations.of(context)!.done),
          ),
        ),
      );
    },
  );
}
