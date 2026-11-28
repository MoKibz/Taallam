import '../core/reading_timer.dart';
import '../core/avatars.dart';
import '../hifz/hifz_lesson_parts.dart';
import '../lesson/lesson_launcher.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../quran/quran_page.dart';
import 'profile_labels.dart';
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
    this.onCall,
    this.onStartInPerson,
  });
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
  Future<StudentProgress> load() =>
      StudentProgress.load(client, widget.student.id);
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.unavailable)));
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
              Row(
                children: [
                  PupilAvatar(student: student, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      student.fullName,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                ],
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
                        builder: (_) => HifzToday(student: student),
                      ),
                    ),
                  ),
                ),
              if (previous != null) ...[
                heading(l.twLast),
                Text(
                  '${localDay(context, previous.startedAt)} · ${attendanceLabel(l, previous.attendance)}',
                ),
              ],
              ...practice(data),
              const Divider(),
              ...details(data),
              const Divider(),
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
          title: Text(widget.student.fullName),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: l.practice),
              Tab(text: l.history),
              Tab(text: l.profileDetails),
            ],
          ),
        ),
        body: FutureBuilder(
          future: progress,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: OutlinedButton(onPressed: refresh, child: Text(l.retry)),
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
    );
  }

  Widget pane(String id, List<Widget> items) => ListView(
    key: PageStorageKey(id),
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
    children: items,
  );

  Widget heading(String title) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );

  List<Widget> practice(StudentProgress data) {
    final open = data.tasks.where((t) => t.status == TaskStatus.set).toList();
    return [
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
      heading(l.today),
      if (open.isEmpty) Text(l.noTask),
      for (final task in open)
        Card(
          child: ListTile(
            onTap: () => openPage(data, task.fromWord, endWord: task.toWord),
            title: Text(taskKindLabel(l, task.kind)),
            subtitle: Text(
              [
                '${task.fromWord} – ${task.toWord}',
                if (task.dueDate != null)
                  l.dueBy(localDay(context, task.dueDate!)),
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
      heading(l.repeatedWords),
      if (data.repeatedWords.isEmpty) Text(l.noPractice),
      for (final item in data.repeatedWords.entries)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: widget.teacherWorkspace
              ? RecordWord(
                  wordId: item.key,
                  layout: widget.student.mushafLayout,
                )
              : const Icon(LucideIcons.rotateCcw),
          title: Text(l.wordInLessons(item.key, item.value)),
          subtitle: Text(
            l.fromAyah(item.key.substring(0, item.key.lastIndexOf(':'))),
          ),
          onTap: () => openPage(data, item.key),
        ),
      heading(l.lastLessonWords),
      if (data.lastLessonWords.isEmpty) Text(l.noPractice),
      Wrap(
        spacing: 8,
        children: [
          for (final word in data.lastLessonWords)
            ActionChip(
              label: Text(l.lessonWord(word)),
              onPressed: () => openPage(data, word),
            ),
        ],
      ),
      if (data.repeatedTypes.isNotEmpty) heading(l.repeatedTypes),
      for (final row in data.repeatedTypes)
        Text(
          l.typeCount(
            mistakeLabel(
              l,
              MistakeType.values.byName(
                row['type'] == 'wrong_word'
                    ? 'wrongWord'
                    : row['type'] as String,
              ),
            ),
            row['mark_count'] as int,
            row['total_marks'] as int,
          ),
        ),
    ];
  }

  List<Widget> history(StudentProgress data) => [
    heading(l.markHistory),
    OutlinedButton.icon(
      onPressed: () => openPage(data, data.marks.firstOrNull?.wordId),
      icon: const Icon(LucideIcons.bookOpen),
      label: Text(l.markHistory),
    ),
    heading(l.history),
    if (data.sessions.isEmpty) Text(l.noHistory),
    for (final lesson in data.sessions)
      Builder(
        builder: (context) {
          final marks = data.marks
              .where((m) => m.sessionId == lesson.id)
              .toList();
          return ExpansionTile(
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
              if (lesson.fromWord != null)
                ListTile(
                  title: Text(l.range),
                  subtitle: Text(
                    '${lesson.fromWord} – ${lesson.toWord ?? lesson.fromWord}',
                  ),
                  onTap: () =>
                      openPage(data, lesson.fromWord, endWord: lesson.toWord),
                ),
              if (marks.isEmpty) ListTile(title: Text(l.noMarks)),
              for (final mark in marks)
                ListTile(
                  title: Text(
                    '${l.lessonWord(mark.wordId)} · ${mistakeLabel(l, mark.type)}',
                  ),
                  subtitle: mark.note == null ? null : Text(mark.note!),
                  onTap: () => openPage(data, mark.wordId),
                ),
            ],
          );
        },
      ),
    if (data.tasks.any((t) => t.status != TaskStatus.set))
      heading(l.taskHistory),
    for (final task in data.tasks.where((t) => t.status != TaskStatus.set))
      ListTile(
        title: Text(taskKindLabel(l, task.kind)),
        subtitle: Text('${task.fromWord} – ${task.toWord}'),
        trailing: Text(task.status == TaskStatus.done ? l.done : l.needsRepeat),
        onTap: () => openPage(data, task.fromWord, endWord: task.toWord),
      ),
  ];

  List<Widget> details(StudentProgress data) {
    final student = widget.student;
    final teacher = widget.role == UserRole.teacher;
    return [
      heading(l.profileDetails),
      Text(
        [
          switch (student.track) {
            StudentTrack.reading => l.reading,
            StudentTrack.hifz => l.hifz,
            StudentTrack.both => l.both,
          },
          switch (student.mushafLayout) {
            MushafLayout.madani15 => l.madani15,
            MushafLayout.indopak15 => l.indopak15,
            MushafLayout.indopak13 => l.indopak13,
          },
        ].join(' · '),
      ),
      for (final person in data.contacts)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(person['full_name'] as String),
          subtitle: Text(
            person['role'] == 'teacher' ? l.currentTeachers : l.currentParents,
          ),
          trailing: person['may_change'] == true
              ? TextButton(
                  onPressed: saving
                      ? null
                      : () => selectTeacher(person['assignment_id'] as String),
                  child: Text(l.changeTeacher),
                )
              : null,
        ),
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
      if (data.notes.isEmpty) Text(l.noNotes),
      for (final note in data.notes)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(note.body),
          subtitle: Text(
            '${noteLabel(l, note.kind)} · ${localDay(context, note.createdAt)}',
          ),
        ),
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
      final page = word == null
          ? 1
          : QuranData.pageOf(word, widget.student.mushafLayout);
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ReadingTimer(
            child: _MarksPage(
              initialPage: page > 0 ? page : 1,
              layout: widget.student.mushafLayout,
              marks: {
                for (final mark in data.marks)
                  mark.wordId:
                      widget.role != UserRole.student &&
                          data.repeatedWords.containsKey(mark.wordId)
                      ? WordHighlight.repeated
                      : WordHighlight.mistake,
              },
              from: word,
              to: endWord,
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.unavailable)));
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.unavailable)));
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

class _MarksPage extends StatefulWidget {
  const _MarksPage({
    required this.initialPage,
    required this.layout,
    required this.marks,
    this.from,
    this.to,
  });
  final int initialPage;
  final MushafLayout layout;
  final Map<String, WordHighlight> marks;
  final String? from, to;
  @override
  State<_MarksPage> createState() => _MarksPageState();
}

class _MarksPageState extends State<_MarksPage> {
  late int page = widget.initialPage;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final pages = {...QuranData.availablePages, page}.toList()..sort();
    return Scaffold(
      appBar: AppBar(title: Text(l.markHistory)),
      body: SafeArea(
        child: Column(
          children: [
            DropdownButton<int>(
              value: page,
              items: [
                for (final p in pages)
                  DropdownMenuItem(value: p, child: Text(l.pageNumber(p))),
              ],
              onChanged: (next) {
                if (next != null) setState(() => page = next);
              },
            ),
            Expanded(
              child: QuranPage(
                page: page,
                layout: widget.layout,
                highlights: {
                  if (widget.from != null) widget.from!: WordHighlight.start,
                  if (widget.to != null) widget.to!: WordHighlight.end,
                  ...widget.marks,
                },
                highlightedVerse: widget.from?.split(':').take(2).join(':'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
