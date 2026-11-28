import '../core/side_notice.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../profile/profile_labels.dart';
import 'review_update.dart';
import 'manual_parent_update.dart';
import '../l10n/teacher_action_strings.dart';
import 'sent_update.dart';
import 'update_store.dart';

class FamilyUpdates extends StatelessWidget {
  const FamilyUpdates({super.key, required this.student, required this.role});
  final Student student;
  final UserRole role;
  @override
  Widget build(BuildContext context) {
    if (role != UserRole.parent && role != UserRole.teacher) {
      return const SizedBox.shrink();
    }
    return _Updates(
      key: ValueKey((student.id, role)),
      student: student,
      parent: role == UserRole.parent,
    );
  }
}

class _Updates extends StatefulWidget {
  const _Updates({super.key, required this.student, required this.parent});
  final Student student;
  final bool parent;
  @override
  State<_Updates> createState() => _UpdatesState();
}

class _UpdatesState extends State<_Updates> {
  late final store = FamilyUpdateStore(Supabase.instance.client);
  late var messages = store.messages(widget.student.id);
  bool opening = false;
  int revision = 0;

  void refresh() => setState(() {
    messages = store.messages(widget.student.id);
    revision++;
  });

  Future<void> review(FamilyMessage item) async {
    setState(() => opening = true);
    try {
      final session = item.message.sessionId;
      if (session == null) {
        final outcome = await openManualUpdate(
          context,
          store,
          [widget.student],
          initialPupil: widget.student,
          existing: item.message,
        );
        if (mounted && outcome != null) refresh();
        return;
      }
      final guardians = await store.guardianNames(widget.student.id);
      if (!mounted) return;
      final outcome = await Navigator.of(context).push<LessonUpdateOutcome>(
        MaterialPageRoute(
          builder: (context) => ReviewUpdate(
            initialLanguage: item.message.contentOrigin == 'legacy_generated'
                ? item.requestedLanguage
                : item.message.language,
            initialBody: item.message.contentOrigin == 'legacy_generated'
                ? ''
                : item.message.body,
            initialSimple: item.message.contentOrigin == 'legacy_generated'
                ? ''
                : item.message.bodySimple ?? '',
            pupilName: widget.student.fullName,
            linkedGuardians: guardians,
            onSaveDraft: (language, text) =>
                store.saveLessonDraft(item.message.id, language, text),
            onApprove: (language, text) =>
                store.send(item.message.id, language, text),
          ),
        ),
      );
      if (mounted && outcome != null) {
        showSideNotice(
          context,
          outcome == LessonUpdateOutcome.sent
              ? AppLocalizations.of(context)!.familySent
              : TeacherActionStrings.of(context).saved,
        );
        refresh();
      }
    } catch (_) {
      if (mounted) {
        showSideNotice(context, AppLocalizations.of(context)!.failedAction);
      }
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return StreamBuilder<List<FamilyMessage>>(
      stream: messages,
      builder: (context, snapshot) {
        final rows = snapshot.data ?? const <FamilyMessage>[];
        final sent =
            rows
                .map((m) => m.message)
                .where(
                  (m) => m.status == MessageStatus.sent && m.sentAt != null,
                )
                .toList()
              ..sort((a, b) => b.sentAt!.compareTo(a.sentAt!));
        final latest = sent.firstOrNull;
        final drafts = rows.where(
          (m) => m.message.status == MessageStatus.draft,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.parent)
              _Summary(
                key: ValueKey((revision, latest?.id)),
                store: store,
                studentId: widget.student.id,
              ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.parent ? l.familyLatest : l.familyDrafts,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (!widget.parent)
                  IconButton(
                    tooltip: TeacherActionStrings.of(context).write,
                    icon: const Icon(LucideIcons.penLine),
                    onPressed: () async {
                      final outcome = await openManualUpdate(context, store, [
                        widget.student,
                      ], initialPupil: widget.student);
                      if (mounted && outcome != null) refresh();
                    },
                  ),
              ],
            ),
            if (snapshot.hasError)
              TextButton(onPressed: refresh, child: Text(l.retry))
            else if (!snapshot.hasData)
              const LinearProgressIndicator()
            else if (widget.parent)
              if (latest == null)
                Text(l.familyNoSent)
              else
                SentUpdate(key: ValueKey(latest.id), message: latest)
            else if (drafts.isEmpty)
              Text(l.familyNoDrafts)
            else
              for (final item in drafts)
                ListTile(
                  key: ValueKey(item.message.id),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.messageSquareText),
                  title: Text(
                    item.message.sessionId == null
                        ? TeacherActionStrings.of(context).manual
                        : TeacherActionStrings.of(context).summary,
                  ),
                  subtitle: Text(localDayTime(context, item.message.createdAt)),
                  trailing: const Icon(LucideIcons.chevronRightDir),
                  enabled: !opening,
                  onTap: () => review(item),
                ),
            if (opening) const LinearProgressIndicator(),
          ],
        );
      },
    );
  }
}

class _Summary extends StatefulWidget {
  const _Summary({super.key, required this.store, required this.studentId});
  final FamilyUpdateStore store;
  final String studentId;
  @override
  State<_Summary> createState() => _SummaryState();
}

class _SummaryState extends State<_Summary> {
  late var summary = widget.store.summary(widget.studentId);
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return FutureBuilder(
      future: summary,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return TextButton(
            onPressed: () => setState(
              () => summary = widget.store.summary(widget.studentId),
            ),
            child: Text(l.retry),
          );
        }
        if (!snapshot.hasData) return const LinearProgressIndicator();
        final data = snapshot.requireData;
        final lesson = data.lesson;
        final duration = data.seconds < 60
            ? l.familySeconds(data.seconds)
            : l.minutesCount(data.seconds ~/ 60);
        return Column(
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.calendarCheck),
              title: Text(l.familyAttendance),
              subtitle: Text(
                lesson == null
                    ? l.familyNoAttendance
                    : '${attendanceLabel(l, lesson.attendance)} · ${localDay(context, lesson.startedAt)}',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.timer),
              title: Text(l.familyWeekly),
              subtitle: Text(duration),
            ),
          ],
        );
      },
    );
  }
}
