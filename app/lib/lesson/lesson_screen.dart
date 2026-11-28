import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../l10n/app_localizations.dart';
import '../hifz/hifz_lesson_parts.dart';
import '../models/models.dart';
import '../quran/quran_page.dart';
import 'call_panel.dart';
import 'lesson_channel.dart';
import 'mark_sheet.dart';
import 'wrap_up_sheet.dart';

export 'lesson_launcher.dart' show IncomingLessonBanner, LessonLauncher;

class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.sessionId, required this.role});
  final String sessionId;
  final UserRole role;
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final client = Supabase.instance.client;
  late final channel = LessonChannel(client, widget.sessionId);
  late Future<Student> loading;
  final mediaKey = GlobalKey();
  bool selecting = false, busy = false, exiting = false;
  String? first;

  @override
  void initState() {
    super.initState();
    channel.addListener(changed);
    loading = load();
  }

  Future<Student> load() async {
    await channel.open();
    await QuranData.load();
    final row = await client
        .from('students')
        .select()
        .eq('id', channel.session!.studentId)
        .single();
    return Student.fromJson(row);
  }

  void changed() {
    if (!mounted) return;
    if (channel.session?.endedAt != null && !exiting) {
      exiting = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.maybePop(context);
        }
      });
    }
    setState(() {});
  }

  @override
  void dispose() {
    channel.removeListener(changed);
    channel.dispose();
    super.dispose();
  }

  Future<void> perform(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.lessonUnavailable),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> wordTapped(String word) async {
    if (busy) return;
    if (selecting) {
      if (first == null) {
        setState(() => first = word);
        return;
      }
      if (QuranData.wordsInRange(first!, word).isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.lessonWrongOrder),
          ),
        );
        return;
      }
      await perform(() async {
        await channel.setRange(first!, word);
        if (mounted) {
          setState(() {
            selecting = false;
            first = null;
          });
        }
      });
      return;
    }
    final existing = channel.page.marks.values
        .where((m) => m['word_id'] == word)
        .firstOrNull;
    if (existing != null) {
      await perform(() => channel.removeMark(existing['id'] as String));
      return;
    }
    final mark = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => MarkSheet(word: word),
    );
    if (mark != null && mounted) {
      await perform(() => channel.addMark({...mark, 'id': const Uuid().v4()}));
    }
  }

  Future<void> finish() async {
    final s = channel.session!;
    final rows = await client
        .from('tasks')
        .select()
        .eq('student_id', s.studentId)
        .eq('status', 'set')
        .order('created_at');
    if (!mounted) return;
    final wrap = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => WrapUpSheet(
        tasks: rows
            .map(StudentTask.fromJson)
            .where(
              (task) => s.track == LessonTrack.hifz
                  ? task.kind != TaskKind.reading
                  : task.kind == TaskKind.reading,
            )
            .toList(),
        first: channel.page.from,
        last: channel.page.to,
        hifz: s.track == LessonTrack.hifz,
      ),
    );
    if (wrap == null || !mounted) return;
    await channel.end(wrap);
    if (mounted && !exiting) {
      exiting = true;
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final s = channel.session, page = channel.page;
    final teacher = widget.role == UserRole.teacher;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          s?.mode == LessonMode.inPerson
              ? l.lessonInPersonTitle
              : l.lessonOnlineTitle,
        ),
      ),
      body: FutureBuilder<Student>(
        future: loading,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => loading = load()),
                child: Text('${l.lessonJoinError}  ${l.retry}'),
              ),
            );
          }
          if (!snapshot.hasData || s == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.endedAt != null) return Center(child: Text(l.lessonEnded));
          final pupil = snapshot.requireData;
          final pages = QuranData.availablePages,
              index = pages.indexOf(page.page);
          final highlights = <String, WordHighlight>{
            if (page.from != null) page.from!: WordHighlight.start,
            if (page.to != null) page.to!: WordHighlight.end,
            for (final mark in page.marks.values)
              mark['word_id'] as String: WordHighlight.mistake,
            if (selecting && first != null) first!: WordHighlight.start,
          };
          final tools = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                pupil.fullName,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (s.mode == LessonMode.online)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: CallPanel(
                    key: mediaKey,
                    refreshLesson: () async {
                      await channel.refresh();
                      return channel.session?.endedAt != null;
                    },
                    session: s,
                    role: widget.role,
                  ),
                ),
              Row(
                children: [
                  if (teacher)
                    IconButton(
                      tooltip: l.lessonPrevPage,
                      onPressed: busy || index <= 0
                          ? null
                          : () => perform(
                              () => channel.setPage(pages[index - 1]),
                            ),
                      icon: const Icon(Icons.chevron_left),
                    ),
                  Expanded(
                    child: Text(
                      l.lessonPage(page.page),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (teacher)
                    IconButton(
                      tooltip: l.lessonNextPage,
                      onPressed: busy || index < 0 || index >= pages.length - 1
                          ? null
                          : () => perform(
                              () => channel.setPage(pages[index + 1]),
                            ),
                      icon: const Icon(Icons.chevron_right),
                    ),
                ],
              ),
              if (page.from != null && page.to != null)
                Text(
                  l.lessonRangeValue(page.from!, page.to!),
                  textAlign: TextAlign.center,
                ),
              if (teacher) ...[
                if (s.track == LessonTrack.hifz)
                  HifzLessonParts(
                    studentId: s.studentId,
                    onSelect: (task) => perform(() async {
                      final target = QuranData.pageOf(
                        task.fromWord,
                        pupil.mushafLayout,
                      );
                      if (target > 0) await channel.setPage(target);
                      await channel.setRange(task.fromWord, task.toWord);
                    }),
                  ),
                if (s.track == LessonTrack.hifz && s.mode == LessonMode.online)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.lessonHide),
                    value: page.hidden,
                    onChanged: busy
                        ? null
                        : (value) => perform(() => channel.setHidden(value)),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              selecting = !selecting;
                              first = null;
                            }),
                      icon: const Icon(Icons.space_bar),
                      label: Text(selecting ? l.lessonCancel : l.lessonRange),
                    ),
                    FilledButton.icon(
                      onPressed: busy ? null : () => perform(finish),
                      icon: const Icon(Icons.check),
                      label: Text(l.lessonWrap),
                    ),
                  ],
                ),
                if (selecting)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      first == null ? l.lessonTapStart : l.lessonTapEnd,
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ],
          );
          // The renderer provides word meanings on the default tap and long press.
          // Only the teacher’s short tap switches to marking or range selection.
          final reader = QuranPage(
            page: page.page,
            layout: pupil.mushafLayout,
            highlights: highlights,
            hidden: page.hidden && !teacher,
            onWordTap: teacher ? wordTapped : null,
          );
          return SafeArea(
            child: LayoutBuilder(
              builder: (context, bounds) {
                if (bounds.maxWidth >= 760) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 680),
                              child: reader,
                            ),
                          ),
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      SizedBox(
                        width: bounds.maxWidth >= 1100 ? 360 : 280,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: tools,
                        ),
                      ),
                    ],
                  );
                }
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [tools, const SizedBox(height: 12), reader],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
