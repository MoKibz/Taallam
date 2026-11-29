import '../follow/follow_client.dart';
import '../follow/follow_screen.dart';
import '../core/side_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/avatars.dart';
import 'family_feature_card.dart';
import '../core/reading_timer.dart';
import '../core/shell/empty_state.dart';
import '../core/theme.dart';
import '../data/schedule.dart';
import '../l10n/app_localizations.dart';
import '../lesson/lesson_launcher.dart';
import '../models/models.dart';
import '../quran/printed_art.dart';
import '../quran/quran_page.dart';
import '../quran/reader_screen.dart';
import '../quran/reading_preference.dart';
import '../quran/references.dart';

(String, String) taskPassage(AppLocalizations l, StudentTask task) =>
    passageParts(l, task.fromWord, task.toWord);

Future<void> openReading(
  BuildContext context,
  MushafLayout layout, {
  String? wordId,
  String? endWord,
  String? studentId,
}) async {
  await QuranData.load();
  final preferred = studentId == null
      ? layout
      : await preferredReadingEdition(studentId, layout);
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ReadingTimer(
        child: ReaderScreen(
          page: wordId == null
              ? QuranData.availablePagesFor(preferred).firstOrNull ?? 1
              : QuranData.pageOf(wordId, preferred),
          layout: preferred,
          onLayoutChanged: studentId == null
              ? null
              : (edition) => saveReadingEdition(studentId, edition),
          wordId: wordId,
          rangeEnd: endWord,
        ),
      ),
    ),
  );
}

Future<void> openFollowReading(BuildContext context, String? wordId) async {
  await QuranData.load();
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => FollowReadingScreen(
        page: wordId == null
            ? 1
            : QuranData.pageOf(wordId, MushafLayout.madani15),
      ),
    ),
  );
}

class StudentHome extends StatefulWidget {
  const StudentHome({super.key, required this.student});
  final Student student;
  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  final db = Supabase.instance.client;
  late final tasks = db
      .from('tasks')
      .stream(primaryKey: ['id'])
      .eq('student_id', widget.student.id)
      .map((rows) {
        final open = rows
            .map(StudentTask.fromJson)
            .where((t) => t.status == TaskStatus.set)
            .toList();
        open.sort(
          (a, b) =>
              (a.dueDate ?? a.createdAt).compareTo(b.dueDate ?? b.createdAt),
        );
        return open;
      });
  late final lessons = db
      .from('sessions')
      .stream(primaryKey: ['id'])
      .eq('student_id', widget.student.id)
      .map((rows) {
        final completed =
            rows
                .map(LessonSession.fromJson)
                .where((s) => s.endedAt != null)
                .toList()
              ..sort((a, b) => b.endedAt!.compareTo(a.endedAt!));
        return completed.firstOrNull?.id;
      })
      .distinct()
      .asyncMap(loadWords);
  late final contacts = db.rpc<List<Map<String, dynamic>>>(
    'student_contacts',
    params: {'p_student': widget.student.id},
  );
  late final edition = QuranData.load();
  bool saving = false;
  String? justRead;

  Future<List<String>> loadWords(String? lesson) async {
    final (repeat, marks, _) = await (
      db
          .from('repeated_words')
          .select('word_id')
          .eq('student_id', widget.student.id)
          .order('session_count', ascending: false)
          .order('word_id'),
      lesson == null
          ? Future.value(<Map<String, dynamic>>[])
          : db
                .from('marks')
                .select('word_id')
                .eq('student_id', widget.student.id)
                .eq('session_id', lesson)
                .order('created_at'),
      edition,
    ).wait;
    return {
          for (final row in [...repeat, ...marks]) row['word_id'] as String,
        }
        .where(
          (id) => QuranData.availablePagesFor(
            widget.student.mushafLayout,
          ).contains(QuranData.pageOf(id, widget.student.mushafLayout)),
        )
        .take(3)
        .toList();
  }

  Future<void> markRead(StudentTask task) async {
    setState(() => saving = true);
    try {
      await db.rpc('mark_task_read', params: {'task_id': task.id});
      if (mounted) setState(() => justRead = task.id);
    } catch (_) {
      if (mounted) {
        showSideNotice(context, AppLocalizations.of(context)!.failedAction);
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final layout = widget.student.mushafLayout;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FutureBuilder<void>(
          future: edition,
          builder: (context, editionState) => StreamBuilder<List<StudentTask>>(
            stream: tasks,
            builder: (context, snapshot) {
              if (snapshot.hasError || editionState.hasError) {
                return Text(l.unavailable);
              }
              if (!snapshot.hasData ||
                  editionState.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator();
              }
              final task = snapshot.requireData.firstOrNull;
              return StudentTaskCard(
                task: task,
                completed:
                    task != null &&
                    (task.selfReadAt != null || justRead == task.id),
                onRead: () => openReading(
                  context,
                  layout,
                  wordId: task?.fromWord,
                  endWord: task?.toWord,
                  studentId: widget.student.id,
                ),
                onDone: task == null || saving ? null : () => markRead(task),
                onFollow: followAvailable
                    ? () => openFollowReading(context, task?.fromWord)
                    : null,
              );
            },
          ),
        ),
        StreamBuilder<List<String>>(
          stream: lessons,
          builder: (context, snap) {
            if (snap.hasError) return Text(l.unavailable);
            if (!snap.hasData) return const SizedBox.shrink();
            return PracticeWords(
              words: snap.requireData,
              layout: layout,
              studentId: widget.student.id,
            );
          },
        ),
        const SizedBox(height: MadrasaSpace.xl),
        IncomingLessonBanner(
          studentId: widget.student.id,
          role: UserRole.student,
          idle: FutureBuilder<List<Map<String, dynamic>>>(
            future: contacts,
            builder: (context, snap) {
              final names = (snap.data ?? [])
                  .where((row) => row['role'] == 'teacher')
                  .map((row) => row['full_name'] as String)
                  .toList();
              return IdleLesson(studentId: widget.student.id, teachers: names);
            },
          ),
        ),
      ],
    );
  }
}

class StudentTaskCard extends StatelessWidget {
  const StudentTaskCard({
    super.key,
    required this.task,
    required this.completed,
    required this.onRead,
    required this.onDone,
    this.onFollow,
  });
  final StudentTask? task;
  final bool completed;
  final VoidCallback onRead;
  final VoidCallback? onDone;

  /// Opens the trial read-aloud helper. Null hides the button.
  final VoidCallback? onFollow;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final passage = task == null ? null : taskPassage(l, task!);
    final colors = context.colors;
    return FamilyFeatureCard(
      icon: LucideIcons.bookOpen,
      label: l.today,
      title: passage?.$1 ?? l.noTask,
      detail: passage?.$2,
      actions: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(
              shape: const StadiumBorder(),
              minimumSize: const Size(100, 48),
              backgroundColor: colors.accent,
              foregroundColor: colors.onAccent,
            ),
            onPressed: onRead,
            icon: const Icon(LucideIcons.bookOpen, size: 17),
            label: Text(l.homeRead),
          ),
          if (task != null)
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: colors.surface.withValues(alpha: .8),
                shape: const StadiumBorder(),
                minimumSize: const Size(80, 48),
                foregroundColor: colors.ink,
                side: BorderSide(color: colors.accent.withValues(alpha: .35)),
              ),
              onPressed: completed ? null : onDone,
              icon: const Icon(LucideIcons.check, size: 17),
              label: Text(completed ? l.homeReadAlready : l.done),
            ),
          if (onFollow != null)
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: colors.surface.withValues(alpha: .8),
                shape: const StadiumBorder(),
                minimumSize: const Size(80, 48),
                foregroundColor: colors.ink,
                side: BorderSide(color: colors.accent.withValues(alpha: .35)),
              ),
              onPressed: onFollow,
              icon: const Icon(LucideIcons.mic, size: 17),
              label: Text(l.followOpen),
            ),
        ],
      ),
    );
  }
}

class PracticeWords extends StatelessWidget {
  const PracticeWords({
    super.key,
    required this.words,
    required this.layout,
    this.studentId,
  });
  final String? studentId;
  final List<String> words;
  final MushafLayout layout;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (words.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: MadrasaSpace.sm),
        child: EmptyState(
          icon: LucideIcons.sparkles,
          title: l.shellNothingToGoOver,
          message: l.shellGoOverHint,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: MadrasaSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.homeGoOver,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: MadrasaSpace.sm),
          LayoutBuilder(
            builder: (context, box) {
              // Three tiles share a narrow phone; one or two keep this width.
              final tile = ((box.maxWidth - 2 * MadrasaSpace.sm) / 3).clamp(
                MadrasaSpace.tap,
                132.0,
              );
              return Row(
                children: [
                  for (final (i, id) in words.take(3).indexed) ...[
                    if (i > 0) const SizedBox(width: MadrasaSpace.sm),
                    SizedBox(
                      width: tile,
                      child: FutureBuilder<PrintedPage>(
                        future: QuranData.page(
                          QuranData.pageOf(id, layout),
                          layout,
                        ),
                        builder: (context, snap) {
                          final page = snap.data;
                          final word = page?.words
                              .where((w) => w.id == id)
                              .firstOrNull;
                          return SizedBox(
                            height: 72,
                            child: Card(
                              margin: EdgeInsets.zero,
                              color: context.colors.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(23),
                                side: BorderSide(color: context.colors.line),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Semantics(
                                label: word == null
                                    ? verseReference(l, id)
                                    : l.quranWordLabel(
                                        word.text,
                                        verseReference(l, id),
                                      ),
                                button: true,
                                child: InkWell(
                                  onTap: () => openReading(
                                    context,
                                    layout,
                                    wordId: id,
                                    studentId: studentId,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: MadrasaSpace.md,
                                      vertical: MadrasaSpace.md,
                                    ),
                                    child: word == null
                                        ? const SizedBox.shrink()
                                        : PrintedWord(page: page!, word: word),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class IdleLesson extends ConsumerWidget {
  const IdleLesson({
    super.key,
    required this.studentId,
    this.teachers = const [],
    this.featured = false,
  });
  final String studentId;
  final List<String> teachers;
  final bool featured;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final next = ref.watch(nextLessonProvider(studentId));
    final when = switch (next) {
      AsyncData(value: final at?) => lessonTimeLabel(context, at),
      AsyncData() => l.homeNoLessonTime,
      _ => null,
    };
    if (featured) {
      if (next.hasError) return Text(l.unavailable);
      if (when == null) return const LinearProgressIndicator();
      return FamilyFeatureCard(
        icon: LucideIcons.calendarClock,
        label: l.homeNextLesson,
        title: when,
        detail: next is AsyncData && next.value == null
            ? l.shellNoLessonHint
            : null,
        warm: true,
      );
    }
    if (next case AsyncData(value: null)) {
      return EmptyState(
        icon: LucideIcons.calendarClock,
        title: l.homeNoLessonTime,
        message: teachers.isEmpty ? l.shellNoLessonHint : teachers.join(' · '),
      );
    }
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(MadrasaSpace.lg),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(MadrasaRadius.card),
      ),
      child: MergeSemantics(
        child: Row(
          children: [
            if (teachers.length == 1)
              TeacherAvatar(name: teachers.first, size: 44)
            else
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.surface2,
                  borderRadius: BorderRadius.circular(MadrasaRadius.card),
                ),
                child: Icon(LucideIcons.clock, color: c.ink2, size: 22),
              ),
            const SizedBox(width: MadrasaSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.homeNextLesson,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    [?when, ...teachers].join(' · '),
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
    );
  }
}
