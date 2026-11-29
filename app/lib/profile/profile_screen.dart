import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'reading_record_export.dart';
import '../core/side_notice.dart';
import '../l10n/teacher_tools_strings.dart';
import '../l10n/wrap_strings.dart';
import '../core/reading_timer.dart';
import '../core/avatars.dart';
import '../core/profile_card.dart';
import '../hifz/hifz_lesson_parts.dart';
import '../lesson/lesson_launcher.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../quran/quran_page.dart';
import '../quran/reader_screen.dart';
import '../quran/reading_preference.dart';
import '../quran/references.dart';
import 'profile_labels.dart';
import '../register/attendance_selector.dart';
import 'record_word.dart';
import 'student_progress.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.student,
    required this.role,
    this.teacherWorkspace = false,
    this.embedded = false,
    this.onAssignmentChanged,
    this.onSettings,
    this.revision = 0,
    this.onCall,
    this.onStartInPerson,
  });
  final VoidCallback? onSettings;
  final int revision;
  final Student student;
  final UserRole role;
  final VoidCallback? onCall, onStartInPerson, onAssignmentChanged;
  final bool teacherWorkspace, embedded;
  @override
  State<ProfileScreen> createState() => _ProfileState();
}

class _ProfileState extends State<ProfileScreen> {
  final client = Supabase.instance.client;
  late Future<StudentProgress> progress = load();
  bool saving = false;
  Future<StudentProgress> load() async {
    await QuranData.load();
    return StudentProgress.load(client, widget.student.id);
  }

  @override
  void didUpdateWidget(ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) progress = load();
  }

  void refresh() => setState(() {
    progress = load();
  });
  AppLocalizations get l => AppLocalizations.of(context)!;

  Future<void> change(Future<void> Function() action) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        showSideNotice(context, l.unavailable);
      }
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
          progress = load();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.teacherWorkspace) {
      final student = widget.student;
      final body = FutureBuilder<StudentProgress>(
        future: progress,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(onPressed: refresh, child: Text(l.retry)),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.requireData;
          final previous = data.sessions
              .where((s) => s.endedAt != null)
              .firstOrNull;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              ProfileCard(
                name: student.fullName,
                avatar: PupilAvatar(student: student, size: 56),
                detail: trackLabel(student.track),
              ),
              const SizedBox(height: 16),
              LessonLauncher(student: student),
              if (student.track != StudentTrack.reading)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    icon: const Icon(LucideIcons.bookOpen),
                    label: Text(l.hifz),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            HifzToday(student: student, family: false),
                      ),
                    ),
                  ),
                ),
              ...handover(data),
              ...tasks(data),
              if (previous != null) ...lastLesson(data, previous),
              ...words(data),
              ...details(data),
              ...history(data),
            ],
          );
        },
      );
      return widget.embedded
          ? body
          : Scaffold(
              appBar: AppBar(title: Text(l.record)),
              body: body,
            );
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: widget.onSettings != null ? 0 : kToolbarHeight,
          automaticallyImplyLeading: widget.onSettings == null,
          title: widget.onSettings == null ? Text(l.record) : null,
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: l.practice),
              Tab(text: l.history),
              Tab(text: l.profileDetails),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: ProfileCard(
                      name: widget.student.fullName,
                      avatar: PupilAvatar(student: widget.student, size: 48),
                      detail: trackLabel(widget.student.track),
                    ),
                  ),
                  if (widget.onSettings != null)
                    IconButton(
                      tooltip: TeacherToolsStrings.of(context).settings,
                      icon: const Icon(LucideIcons.settings),
                      onPressed: widget.onSettings,
                    ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder(
                future: progress,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: OutlinedButton(
                        onPressed: refresh,
                        child: Text(l.retry),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final data = snapshot.requireData;
                  return TabBarView(
                    children: [
                      pane('practice', practice(data)),
                      pane('history', history(data)),
                      pane('details', details(data)),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget pane(String id, List<Widget> items) => ListView(
    key: PageStorageKey(id),
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
    children: items,
  );

  /// A small, quiet section label, the same as the teacher's Today.
  Widget heading(String title) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(
      title,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: context.colors.ink3,
        fontSize: MadrasaType.small,
      ),
    ),
  );

  /// Rows gathered on one surface, the same card as the teacher's Today.
  Widget group(List<Widget> rows) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: context.colors.surface,
      border: Border.all(color: context.colors.line),
      borderRadius: BorderRadius.circular(MadrasaRadius.card),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0)
            const Divider(
              height: 1,
              indent: MadrasaSpace.md,
              endIndent: MadrasaSpace.md,
            ),
          row,
        ],
      ],
    ),
  );

  Widget quiet(String text) => Text(
    text,
    style: Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: context.colors.ink2),
  );

  Widget badge(IconData icon) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: context.colors.surface2,
      shape: BoxShape.circle,
    ),
    child: Icon(icon, size: 20, color: context.colors.ink2),
  );

  String trackLabel(StudentTrack track) => switch (track) {
    StudentTrack.reading => l.reading,
    StudentTrack.hifz => l.hifz,
    StudentTrack.both => l.both,
  };

  List<Widget> handover(StudentProgress data) {
    final next = data.tasks
        .where((task) => task.status == TaskStatus.set)
        .firstOrNull;
    final note = data.notes.fold<StudentNote?>(
      null,
      (latest, item) =>
          latest == null || item.createdAt.isAfter(latest.createdAt)
          ? item
          : latest,
    );
    final recent = <String, MistakeMark>{};
    for (final lesson in data.sessions.where((item) => item.endedAt != null)) {
      for (final mark in data.marks.where(
        (item) => item.sessionId == lesson.id,
      )) {
        recent.putIfAbsent(mark.annotationId, () => mark);
      }
      if (recent.length >= 3) break;
    }
    if (next == null && recent.isEmpty && note == null) return [];
    return [
      if (next != null)
        Card(
          child: ListTile(
            leading: const Icon(LucideIcons.bookOpen),
            title: Text(l.lessonNext),
            subtitle: Text(rangeReference(l, next.fromWord, next.toWord)),
            trailing: const Icon(LucideIcons.chevronRightDir),
            onTap: () => openPage(data, next.fromWord, endWord: next.toWord),
          ),
        ),
      if (note != null)
        Card(
          child: ListTile(
            leading: const Icon(LucideIcons.notebookPen),
            title: Text(l.profileNotes),
            subtitle: Text(
              '${localDay(context, note.createdAt)}\n${note.body}',
            ),
          ),
        ),
      if (recent.isNotEmpty) ...[
        heading(l.markHistory),
        group([
          for (final mark in recent.values.take(3))
            wordTile(
              data,
              mark.wordId,
              detail:
                  '${localDay(context, mark.createdAt)} · ${mistakeLabel(l, mark.type)}',
              note: mark.note,
            ),
        ]),
      ],
    ];
  }

  /// The last lesson, with a teacher note written that day if there is one.
  /// Notes are not linked to a lesson, so the day is the only link.
  List<Widget> lastLesson(StudentProgress data, LessonSession lesson) {
    final start = lesson.startedAt.toLocal();
    final note = data.notes
        .where((n) => DateUtils.isSameDay(n.createdAt.toLocal(), start))
        .lastOrNull;
    final from = lesson.fromWord;
    return [
      heading(l.twLast),
      Card(
        child: ListTile(
          onTap: from == null
              ? null
              : () => openPage(data, from, endWord: lesson.toWord),
          title: Text(
            [
              localDay(context, lesson.startedAt),
              attendanceLabel(l, lesson.attendance),
            ].join(' · '),
          ),
          subtitle: Text(
            [
              if (from != null) rangeReference(l, from, lesson.toWord ?? from),
              l.markCount(
                data.marks
                    .where((m) => m.sessionId == lesson.id)
                    .map((m) => m.annotationId)
                    .toSet()
                    .length,
              ),
              if (note != null) note.body,
            ].join('\n'),
          ),
        ),
      ),
    ];
  }

  List<Widget> practice(StudentProgress data) => [
    if (widget.role == UserRole.parent)
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: OutlinedButton.icon(
          onPressed: () => openPage(data, data.marks.lastOrNull?.wordId),
          icon: const Icon(LucideIcons.bookMarked),
          label: Text(l.markHistory),
        ),
      ),
    if (widget.onCall != null || widget.onStartInPerson != null)
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (widget.onCall != null)
            FilledButton.icon(
              onPressed: widget.onCall,
              icon: const Icon(LucideIcons.video),
              label: Text(l.startCall),
            ),
          if (widget.onStartInPerson != null)
            OutlinedButton.icon(
              onPressed: widget.onStartInPerson,
              icon: const Icon(LucideIcons.graduationCap),
              label: Text(l.startInPerson),
            ),
        ],
      ),
    ...tasks(data),
    ...words(data),
  ];

  List<Widget> tasks(StudentProgress data) {
    final open = data.tasks.where((t) => t.status == TaskStatus.set).toList();
    return [
      heading(l.today),
      if (open.isEmpty) Text(l.noTask),
      for (final task in open)
        Card(
          child: ListTile(
            onTap: () => openPage(data, task.fromWord, endWord: task.toWord),
            title: Text(rangeReference(l, task.fromWord, task.toWord)),
            subtitle: Text(
              [
                [
                  taskKindLabel(l, task.kind),
                  if (task.dueDate != null)
                    l.dueBy(localDay(context, task.dueDate!)),
                ].join(' · '),
                if (task.selfReadAt != null)
                  l.readOn(localDay(context, task.selfReadAt!)),
              ].join('\n'),
            ),
            trailing: widget.role == UserRole.student && task.selfReadAt == null
                ? TextButton(
                    onPressed: saving
                        ? null
                        : () => change(() async {
                            await client.rpc(
                              'mark_task_read',
                              params: {'task_id': task.id},
                            );
                          }),
                    child: Text(l.readThis),
                  )
                : const Icon(LucideIcons.chevronRightDir),
          ),
        ),
    ];
  }

  /// One recorded word: its printed picture beside its readable ayah.
  Widget wordTile(
    StudentProgress data,
    String wordId, {
    String? detail,
    String? note,
    String? endWord,
  }) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: MadrasaSpace.md),
    leading: RecordWord(wordId: wordId, layout: widget.student.mushafLayout),
    title: Text(rangeReference(l, wordId, endWord ?? wordId)),
    subtitle: detail == null && note == null
        ? null
        : Text([?detail, ?note].join('\n')),
    onTap: () => openPage(data, wordId, endWord: endWord),
  );

  List<Widget> words(StudentProgress data) => [
    heading(l.repeatedWords),
    if (data.repeatedWords.isEmpty)
      quiet(l.noPractice)
    else
      group([
        for (final item in data.repeatedWords.entries)
          wordTile(data, item.key, detail: l.wordInLessons(item.value)),
      ]),
    heading(l.lastLessonWords),
    if (data.lastLessonWords.isEmpty)
      quiet(l.noPractice)
    else
      group([for (final word in data.lastLessonWords) wordTile(data, word)]),
    if (data.repeatedTypes.isNotEmpty) heading(l.repeatedTypes),
    for (final row in data.repeatedTypes)
      quiet(
        l.typeCount(
          mistakeLabel(
            l,
            MistakeType.values.byName(
              row['type'] == 'wrong_word' ? 'wrongWord' : row['type'] as String,
            ),
          ),
          row['mark_count'] as int,
          row['total_marks'] as int,
        ),
      ),
  ];

  List<Widget> history(StudentProgress data) => [
    heading(l.markHistory),
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        onPressed: () => openPage(data, data.marks.lastOrNull?.wordId),
        icon: const Icon(LucideIcons.bookOpen),
        label: Text(l.markHistory),
      ),
    ),
    heading(l.history),
    if (data.sessions.isEmpty) Text(l.noHistory),
    for (final lesson in data.sessions)
      Builder(
        builder: (context) {
          final marks = <String, List<MistakeMark>>{};
          for (final mark in data.marks.where(
            (m) => m.sessionId == lesson.id,
          )) {
            (marks[mark.annotationId] ??= []).add(mark);
          }
          for (final group in marks.values) {
            group.sort((a, b) => a.wordIndex.compareTo(b.wordIndex));
          }
          final from = lesson.fromWord;
          return ExpansionTile(
            key: PageStorageKey('profile-history-${lesson.id}'),
            tilePadding: EdgeInsets.zero,
            title: Text(localDay(context, lesson.startedAt)),
            subtitle: Text(
              [
                lesson.mode == LessonMode.online ? l.onlineLesson : l.inPerson,
                attendanceLabel(l, lesson.attendance),
                if (lesson.endedAt != null)
                  l.minutesCount(
                    lesson.endedAt!.difference(lesson.startedAt).inMinutes,
                  ),
                l.markCount(marks.length),
              ].join(' · '),
            ),
            children: [
              if (lesson.homeworkInstruction != null)
                ListTile(
                  title: Text(WrapStrings.of(context).instruction),
                  subtitle: Text(lesson.homeworkInstruction!),
                ),
              if (widget.role == UserRole.teacher)
                AttendanceSelector(
                  key: ValueKey('history-attendance-${lesson.id}'),
                  value: lesson.attendance,
                  onChanged: saving
                      ? null
                      : (replacement) => change(
                          () => correctLessonAttendance(
                            client,
                            lesson,
                            replacement,
                          ),
                        ),
                ),
              if (from != null)
                ListTile(
                  title: Text(l.range),
                  subtitle: Text(
                    rangeReference(l, from, lesson.toWord ?? from),
                  ),
                  onTap: () => openPage(data, from, endWord: lesson.toWord),
                ),
              if (marks.isEmpty) ListTile(title: Text(l.noMarks)),
              for (final group in marks.values)
                wordTile(
                  data,
                  group.first.wordId,
                  endWord: group.last.wordId,
                  detail: [
                    mistakeLabel(l, group.first.type),
                    if (group.length > 1)
                      '${group.first.wordId} – ${group.last.wordId}',
                  ].join(' · '),
                  note: group.first.note,
                ),
            ],
          );
        },
      ),
    if (data.tasks.any((t) => t.status != TaskStatus.set))
      heading(l.taskHistory),
    for (final task in data.tasks.where((t) => t.status != TaskStatus.set))
      ListTile(
        title: Text(rangeReference(l, task.fromWord, task.toWord)),
        subtitle: Text(taskKindLabel(l, task.kind)),
        trailing: Text(task.status == TaskStatus.done ? l.done : l.needsRepeat),
        onTap: () => openPage(data, task.fromWord, endWord: task.toWord),
      ),
  ];

  List<Widget> details(StudentProgress data) {
    final student = widget.student;
    final teacher = widget.role == UserRole.teacher;
    return [
      heading(l.profileDetails),
      if (!widget.teacherWorkspace) Text(trackLabel(student.track)),
      if (!widget.teacherWorkspace)
        Text(switch (student.mushafLayout) {
          MushafLayout.madani15 => l.madani15,
          MushafLayout.indopak15 => l.indopak15,
          MushafLayout.indopak13 => l.indopak13,
        }, style: Theme.of(context).textTheme.bodySmall),
      if (data.contacts.isNotEmpty)
        group([
          for (final person in data.contacts)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: MadrasaSpace.md,
              ),
              leading: badge(
                person['role'] == 'teacher'
                    ? LucideIcons.graduationCap
                    : LucideIcons.usersRound,
              ),
              title: Text(person['full_name'] as String),
              subtitle: Text(
                person['role'] == 'teacher'
                    ? l.currentTeachers
                    : l.currentParents,
              ),
              trailing: person['may_change'] == true
                  ? TextButton(
                      onPressed: saving
                          ? null
                          : () => selectTeacher(
                              person['assignment_id'] as String,
                            ),
                      child: Text(l.changeTeacher),
                    )
                  : null,
            ),
        ]),
      heading(l.profileNotes),
      if (teacher)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            onPressed: saving ? null : () => addItem(true),
            icon: const Icon(LucideIcons.plus),
            label: Text(l.addNote),
          ),
        ),
      if (data.notes.isEmpty) quiet(l.noNotes),
      if (data.notes.isNotEmpty) const SizedBox(height: MadrasaSpace.sm),
      if (data.notes.isNotEmpty)
        group([
          for (final note in data.notes)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: MadrasaSpace.md,
                vertical: MadrasaSpace.xs,
              ),
              title: Text(note.body),
              subtitle: Text(
                '${noteLabel(l, note.kind)} · ${localDay(context, note.createdAt)}',
              ),
            ),
        ]),
      heading(l.knowledge),
      if (teacher)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            onPressed: saving ? null : () => addItem(false),
            icon: const Icon(LucideIcons.plus),
            label: Text(l.addKnowItem),
          ),
        ),
      if (data.knowledge.isEmpty) Text(l.noKnowledge),
      for (final item in data.knowledge)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(item.label),
          subtitle: Text(
            item.status == KnowledgeStatus.know ? l.know : l.dontKnow,
          ),
          trailing: teacher
              ? Switch(
                  value: item.status == KnowledgeStatus.know,
                  onChanged: saving
                      ? null
                      : (known) => change(() async {
                          await client
                              .from('know_items')
                              .update({'status': known ? 'know' : 'dont_know'})
                              .eq('id', item.id);
                        }),
                )
              : null,
        ),
    ];
  }

  Future<void> openPage(
    StudentProgress data,
    String? word, {
    String? endWord,
  }) async {
    try {
      await QuranData.load();
      if (!mounted) return;
      final student = widget.student;
      final layout = await preferredReadingEdition(
        student.id,
        student.mushafLayout,
      );
      if (!mounted) return;
      final page = word == null ? 1 : QuranData.pageOf(word, layout);
      final markDetails = <String, List<String>>{};
      for (final mark in data.marks.reversed) {
        (markDetails[mark.wordId] ??= []).add(
          [
            localDay(context, mark.createdAt),
            mistakeLabel(l, mark.type),
            ?mark.note,
          ].join(' · '),
        );
      }
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ReadingTimer(
            child: ReaderScreen(
              title: l.markHistory,
              markDetails: markDetails,
              onSaveRecord: widget.role == UserRole.parent
                  ? () async {
                      final labels = AppLocalizations.of(context)!;
                      final bytes = await readingRecordHtml(
                        labels,
                        student,
                        data,
                      );
                      final result = await FilePicker.saveFile(
                        fileName: 'taallam-quran-reading-record.html',
                        bytes: bytes,
                        mimeType: 'text/html',
                      );
                      return kIsWeb || result != null;
                    }
                  : null,
              showPagePicker: true,
              page: page > 0 ? page : 1,
              wordId: word,
              rangeEnd: endWord,
              initialVerse: endWord == null
                  ? word?.split(':').take(2).join(':')
                  : null,
              layout: layout,
              onLayoutChanged:
                  widget.role == UserRole.student ||
                      widget.role == UserRole.parent
                  ? (next) => saveReadingEdition(student.id, next)
                  : null,
              highlights: {
                ?word: WordHighlight.start,
                ?endWord: WordHighlight.end,
                for (final mark in data.marks)
                  mark.wordId:
                      widget.role != UserRole.student &&
                          data.repeatedWords.containsKey(mark.wordId)
                      ? WordHighlight.repeated
                      : WordHighlight.mistake,
              },
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        showSideNotice(context, l.unavailable);
      }
    }
  }

  Future<void> addItem(bool note) async {
    final result = await showDialog<({String text, String kind})>(
      context: context,
      builder: (_) => _ItemDialog(note: note),
    );
    if (result == null || !mounted) return;
    await change(() async {
      if (note) {
        await client.from('notes').insert({
          'student_id': widget.student.id,
          'author_id': client.auth.currentUser!.id,
          'kind': result.kind,
          'body': result.text,
        });
      } else {
        await client.from('know_items').insert({
          'student_id': widget.student.id,
          'status': result.kind,
          'label': result.text,
        });
      }
    });
  }

  Future<void> selectTeacher(String assignment) async {
    try {
      final options = await client.rpc<List<Map<String, dynamic>>>(
        'teacher_choices',
        params: {'p_assignment': assignment},
      );
      if (!mounted) return;
      final selected = await showDialog<String>(
        context: context,
        builder: (dialog) {
          String directId = '';
          return SimpleDialog(
            title: Text(l.changeTeacher),
            children: [
              for (final row in options)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(dialog, row['teacher_id']),
                  child: ListTile(
                    title: Text(row['full_name'] as String),
                    subtitle: Text(row['organisation'] as String),
                  ),
                ),
              if (widget.role == UserRole.parent)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(
                        decoration: InputDecoration(labelText: l.teacherCode),
                        onChanged: (value) => directId = value.trim(),
                      ),
                      TextButton(
                        onPressed: () {
                          if (directId.isNotEmpty) {
                            Navigator.pop(dialog, directId);
                          }
                        },
                        child: Text(l.changeTeacher),
                      ),
                    ],
                  ),
                ),
              if (options.isEmpty && widget.role != UserRole.parent)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l.noOtherTeachers),
                ),
            ],
          );
        },
      );
      if (selected != null && mounted) {
        await change(() async {
          await client.rpc(
            'change_teacher',
            params: {'p_assignment': assignment, 'p_teacher': selected},
          );
          widget.onAssignmentChanged?.call();
        });
      }
    } catch (_) {
      if (mounted) {
        showSideNotice(context, l.unavailable);
      }
    }
  }
}

class _ItemDialog extends StatefulWidget {
  const _ItemDialog({required this.note});
  final bool note;
  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  String text = '';
  late String kind = widget.note ? 'general' : 'dont_know';
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final options = widget.note
        ? {'general': l.general, 'strength': l.strength, 'weakness': l.weakness}
        : {'dont_know': l.dontKnow, 'know': l.know};
    return AlertDialog(
      title: Text(widget.note ? l.addNote : l.addKnowItem),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButton<String>(
            value: kind,
            items: [
              for (final item in options.entries)
                DropdownMenuItem(value: item.key, child: Text(item.value)),
            ],
            onChanged: (v) {
              if (v != null) setState(() => kind = v);
            },
          ),
          TextField(
            autofocus: true,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: widget.note ? l.profileNotes : l.itemLabel,
            ),
            onChanged: (value) => setState(() => text = value.trim()),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: text.isEmpty
              ? null
              : () => Navigator.pop(context, (text: text, kind: kind)),
          child: Text(l.saveItem),
        ),
      ],
    );
  }
}
