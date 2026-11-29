import '../core/side_notice.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import '../auth/student_finished.dart';
import '../core/theme.dart';
import '../core/avatars.dart';
import 'teacher_lesson_host.dart';
import 'lesson_launcher.dart' show lessonTeacherName;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../l10n/app_localizations.dart';
import '../hifz/hifz_lesson_parts.dart';
import '../models/models.dart';
import '../profile/record_word.dart';
import '../quran/quran_page.dart';
import '../quran/references.dart';
import 'call_panel.dart';
import 'confirm_exit.dart';
import 'lesson_reading_page.dart';
import 'compact_call_header.dart';
import 'teacher_page_swipe.dart';
import 'lesson_channel.dart';
import 'mark_sheet.dart';
import 'wrap_up_sheet.dart';

export 'lesson_launcher.dart' show IncomingLessonBanner, LessonLauncher;

class LessonScreen extends StatefulWidget {
  const LessonScreen({
    super.key,
    required this.sessionId,
    required this.role,
    this.onMinimise,
    this.onFinished,
    this.onReturnHome,
    this.keyboardFocus,
    this.media,
  });
  final VoidCallback? onMinimise, onFinished, onReturnHome;
  final FocusNode? keyboardFocus;
  final LessonMediaControls? media;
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
  late final media = widget.media ?? LessonMediaControls();
  Timer? chromeTimer;
  bool chrome = true;
  bool readerZoomed = false;
  bool askingToLeave = false;
  String? teacherName;
  List<String> repeats = [];
  Offset wordPosition = Offset.zero;
  bool selecting = false, busy = false, exiting = false;
  String? first;

  @override
  void initState() {
    super.initState();
    channel.addListener(changed);
    loading = load();
    showChrome();
  }

  Future<Student> load() async {
    await channel.open();
    await QuranData.load();
    final row = await client
        .from('students')
        .select()
        .eq('id', channel.session!.studentId)
        .single();
    final pupil = Student.fromJson(row);
    teacherName = await lessonTeacherName(
      pupil.id,
      channel.session!.teacherId,
    ).catchError((Object _) => null);
    if (widget.role == UserRole.teacher) {
      final rows = await client
          .from('repeated_words')
          .select('word_id')
          .eq('student_id', pupil.id)
          .order('session_count', ascending: false)
          .limit(3);
      repeats = [for (final row in rows) row['word_id'] as String];
    }
    return pupil;
  }

  void changed() {
    if (!mounted) return;
    if (channel.session?.endedAt != null && !exiting) {
      exiting = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final navigator = Navigator.of(context);
        final route = ModalRoute.of(context);
        if (route != null) navigator.popUntil((r) => r == route || r.isFirst);
        if (widget.onFinished != null) {
          widget.onFinished!();
          return;
        }
        if (widget.role == UserRole.student) {
          final studentId = channel.session!.studentId;
          final sessionId = widget.sessionId;
          final returnHome = widget.onReturnHome;
          navigator.pushReplacement(
            MaterialPageRoute<void>(
              builder: (c) => StudentFinished(
                studentId: studentId,
                sessionId: sessionId,
                onDone: () {
                  Navigator.of(c).pop();
                  returnHome?.call();
                },
              ),
            ),
          );
        } else {
          navigator.maybePop();
        }
      });
    }
    setState(() {});
  }

  @override
  void dispose() {
    chromeTimer?.cancel();
    if (widget.media == null) media.dispose();
    channel.removeListener(changed);
    channel.dispose();
    super.dispose();
  }

  void showChrome() {
    if (widget.role == UserRole.teacher) return;
    if (!chrome) setState(() => chrome = true);
    chromeTimer?.cancel();
    chromeTimer = Timer(MadrasaMotion.chromeTimeout, () {
      if (mounted) setState(() => chrome = false);
    });
  }

  Future<void> perform(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        showSideNotice(
          context,
          AppLocalizations.of(context)!.lessonUnavailable,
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
        showSideNotice(context, AppLocalizations.of(context)!.lessonWrongOrder);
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
    await markSelection([word]);
  }

  List<LessonPayload>? unconfirmedAnnotation;

  Future<void> markSelection(List<String> words) async {
    if (busy || words.isEmpty) return;
    final mark = await pickMark(words.first);
    if (mark == null || !mounted) return;
    await perform(() async {
      final previous = unconfirmedAnnotation;
      final retry =
          previous != null &&
          previous.length == words.length &&
          previous.first['type'] == mark['type'] &&
          previous.first['note'] == mark['note'] &&
          Iterable<int>.generate(
            words.length,
          ).every((i) => previous[i]['word_id'] == words[i]);
      if (retry) {
        await channel.refresh();
        if (previous.every((m) => channel.page.marks.containsKey(m['id']))) {
          unconfirmedAnnotation = null;
          return;
        }
      }
      final groupId = const Uuid().v4();
      final annotation = retry
          ? previous
          : [
              for (var i = 0; i < words.length; i++)
                {
                  ...mark,
                  'id': const Uuid().v4(),
                  'word_id': words[i],
                  'annotation_id': groupId,
                  'annotation_word_index': i,
                },
            ];
      unconfirmedAnnotation = annotation;
      await channel.addMarks(annotation);
      unconfirmedAnnotation = null;
    });
  }

  Future<Map<String, dynamic>?> pickMark(String word) {
    final picker = MarkSheet(
      word: word,
      page: channel.page.page,
      layout: channel.session!.mushafLayout,
    );
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 840;
    return wide
        ? showGeneralDialog<Map<String, dynamic>>(
            context: context,
            barrierDismissible: true,
            barrierLabel: MaterialLocalizations.of(
              context,
            ).modalBarrierDismissLabel,
            barrierColor: Theme.of(
              context,
            ).colorScheme.scrim.withValues(alpha: .08),
            transitionDuration: MadrasaMotion.sheet,
            pageBuilder: (c, _, _) => SafeArea(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  const margin = 8.0;
                  final width = (bounds.maxWidth - 2 * margin).clamp(
                    0.0,
                    316.0,
                  );
                  final height = (bounds.maxHeight - 2 * margin).clamp(
                    0.0,
                    455.0,
                  );
                  final left = (wordPosition.dx + margin).clamp(
                    margin,
                    (bounds.maxWidth - width - margin).clamp(
                      margin,
                      double.infinity,
                    ),
                  );
                  final top = (wordPosition.dy - 48).clamp(
                    margin,
                    (bounds.maxHeight - height - margin).clamp(
                      margin,
                      double.infinity,
                    ),
                  );
                  return Stack(
                    children: [
                      Positioned(
                        left: left,
                        top: top,
                        width: width,
                        child: Material(
                          elevation: 8,
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxHeight: height),
                            child: picker,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          )
        : showMadrasaSheet<Map<String, dynamic>>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => picker,
          );
  }

  Future<void> requestLeave() async {
    if (askingToLeave || exiting) return;
    askingToLeave = true;
    try {
      if (await confirmLessonExit(context) && mounted && !exiting) {
        exiting = true;
        Navigator.of(context).pop();
      }
    } finally {
      askingToLeave = false;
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
    final ended = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: WrapUpSheet(
            page: channel.page.page,
            layout: s.mushafLayout,
            onSubmit: channel.end,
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
        ),
      ),
    );
    if (ended == true && mounted && !exiting) {
      exiting = true;
      if (widget.onFinished != null) {
        widget.onFinished!();
      } else {
        Navigator.pop(context);
      }
    }
  }

  void selectRange() => setState(() {
    selecting = !selecting;
    first = null;
  });

  Future<void> selectPart(MushafLayout layout, StudentTask task) =>
      perform(() async {
        final target = QuranData.pageOf(task.fromWord, layout);
        if (target > 0) await channel.setPage(target);
        await channel.setRange(task.fromWord, task.toWord);
      });

  String mistakeLabel(String type, AppLocalizations l) => switch (type) {
    'tajweed' => l.lessonTajweed,
    'pronunciation' => l.lessonPronunciation,
    'forgot' => l.lessonForgot,
    'wrong_word' => l.lessonWrongWord,
    'stop' => l.lessonStop,
    _ => type,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final isTeacher = widget.role == UserRole.teacher;
    final screen = Scaffold(
      backgroundColor: context.colors.paper,
      body: SafeArea(
        child: FutureBuilder<Student>(
          future: loading,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () => setState(() {
                    loading = load();
                  }),
                  child: Text('${l.lessonJoinError}  ${l.retry}'),
                ),
              );
            }
            final s = channel.session, pupil = snapshot.data;
            if (pupil == null || s == null) {
              return const Center(child: CircularProgressIndicator());
            }
            if (s.endedAt != null) return Center(child: Text(l.lessonEnded));
            final page = channel.page;
            final wide = isTeacher && MediaQuery.sizeOf(context).width >= 840;
            final online = s.mode == LessonMode.online;
            final hifz =
                isTeacher &&
                pupil.track != StudentTrack.reading &&
                s.track == LessonTrack.hifz;
            final name = pupil.fullName.split(' ').first;
            final pages = QuranData.availablePagesFor(s.mushafLayout);
            final idx = pages.indexOf(page.page);
            VoidCallback? turn(int step) =>
                isTeacher &&
                    !busy &&
                    idx >= 0 &&
                    idx + step >= 0 &&
                    idx + step < pages.length
                ? () => perform(() => channel.setPage(pages[idx + step]))
                : null;
            final next = IconButton(
              tooltip: l.lessonNextPage,
              icon: const Icon(LucideIcons.chevronRight),
              onPressed: turn(1),
            );
            final previous = IconButton(
              tooltip: l.lessonPrevPage,
              icon: const Icon(LucideIcons.chevronLeft),
              onPressed: turn(-1),
            );
            final ltr = Directionality.of(context) == TextDirection.ltr;
            final leadingPage = ltr ? previous : next;
            final trailingPage = ltr ? next : previous;
            final finishButton = FilledButton(
              onPressed: busy ? null : () => perform(finish),
              style: FilledButton.styleFrom(
                backgroundColor: context.colors.mark,
                foregroundColor: context.colors.onAccent,
              ),
              child: Text(l.lessonFinish),
            );
            final rangeLabel = page.from == null || page.to == null
                ? l.lessonRangeTitle
                : rangeReference(l, page.from!, page.to!);
            final hide = OutlinedButton.icon(
              icon: Icon(page.hidden ? LucideIcons.eyeOff : LucideIcons.eye),
              onPressed: busy
                  ? null
                  : () => perform(() => channel.setHidden(!page.hidden)),
              label: Text(
                page.hidden ? l.lessonHiddenFrom(name) : l.lessonHideFrom(name),
              ),
            );
            final marks = l.lessonMarkCount(page.annotations.length);
            final markCounts = <String, int>{};
            for (final mark in page.marks.values) {
              final word = mark['word_id'] as String;
              markCounts.update(word, (n) => n + 1, ifAbsent: () => 1);
            }
            final reader = TeacherPageSwipe(
              canTurn: () => isTeacher && !readerZoomed && !busy && !selecting,
              onTurn: (step) => turn(step)?.call(),
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) {
                  wordPosition = e.position;
                  showChrome();
                },
                child: ColoredBox(
                  color: context.colors.quranPage,
                  child: LessonReadingPage(
                    page: page.page,
                    initialWord: page.from,
                    layout: s.mushafLayout,
                    hidden: page.hidden && !isTeacher,
                    rangeStart: page.from,
                    rangeEnd: page.to,
                    markCounts: markCounts,
                    highlights: {
                      if (isTeacher)
                        for (final word in repeats)
                          word: WordHighlight.repeated,
                      if (page.from != null) page.from!: WordHighlight.start,
                      if (page.to != null) page.to!: WordHighlight.end,
                      for (final m in page.marks.values)
                        m['word_id'] as String:
                            isTeacher && repeats.contains(m['word_id'])
                            ? WordHighlight.repeated
                            : WordHighlight.mistake,
                      if (selecting && first != null)
                        first!: WordHighlight.start,
                    },
                    onZoomChanged: (zoomed) => readerZoomed = zoomed,
                    onWordTap: isTeacher ? wordTapped : null,
                    onMarkSelection: isTeacher && !busy ? markSelection : null,
                    onSetReadingRange: isTeacher && !busy
                        ? (start, end) =>
                              perform(() => channel.setRange(start, end))
                        : null,
                  ),
                ),
              ),
            );
            final call = online
                ? CallPanel(
                    key: mediaKey,
                    controls: media,
                    teacherName: teacherName ?? l.teacher,
                    wide: wide,
                    session: s,
                    role: widget.role,
                    refreshLesson: () async {
                      await channel.refresh();
                      return channel.session?.endedAt != null;
                    },
                  )
                : null;
            List<Widget> mediaButtons() => [
              if (widget.role != UserRole.parent)
                ListenableBuilder(
                  listenable: media,
                  builder: (c, _) => IconButton(
                    tooltip: media.microphoneOn ? l.lessonMute : l.lessonUnmute,
                    onPressed: media.canMute ? media.toggleMic : null,
                    icon: Icon(
                      media.microphoneOn ? LucideIcons.mic : LucideIcons.micOff,
                    ),
                  ),
                ),
              if (isTeacher)
                ListenableBuilder(
                  listenable: media,
                  builder: (c, _) => IconButton(
                    tooltip: media.cameraOn
                        ? l.lessonCamera
                        : l.lessonCameraOff,
                    onPressed: media.canUseCamera ? media.toggleCamera : null,
                    icon: Icon(
                      media.cameraOn ? LucideIcons.video : LucideIcons.videoOff,
                    ),
                  ),
                ),
            ];
            if (!isTeacher) {
              return Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => showChrome(),
                child: Column(
                  children: [
                    if (call != null) CompactCallHeader(panel: call),
                    Expanded(child: reader),
                    IgnorePointer(
                      ignoring: !chrome,
                      child: ExcludeSemantics(
                        excluding: !chrome,
                        child: AnimatedOpacity(
                          opacity: chrome ? 1 : 0,
                          duration: MadrasaMotion.standard,
                          child: SafeArea(
                            top: false,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ...mediaButtons(),
                                TextButton.icon(
                                  key: const ValueKey('lesson-leave'),
                                  onPressed: requestLeave,
                                  icon: const Icon(LucideIcons.phoneOff),
                                  label: Text(l.lessonLeave),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            Widget rangeTools({required bool sheet}) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.lessonRangeTitle),
                  subtitle: Text(rangeLabel),
                  trailing: IconButton(
                    tooltip: l.lessonRange,
                    icon: const Icon(LucideIcons.pencil),
                    onPressed: busy
                        ? null
                        : () {
                            if (sheet) Navigator.pop(context);
                            selectRange();
                          },
                  ),
                ),
                if (hifz)
                  HifzLessonParts(
                    studentId: pupil.id,
                    onSelect: (t) => selectPart(s.mushafLayout, t),
                  ),
                if (hifz && online) hide,
                const Divider(),
                Text(
                  l.lessonMarksTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (page.marks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(marks),
                  ),
                for (final group in page.annotations)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: RecordWord(
                      wordId: group.first['word_id'] as String,
                      layout: s.mushafLayout,
                    ),
                    title: Text(mistakeLabel(group.first['type'] as String, l)),
                    subtitle: Text(
                      [
                        if (group.length == 1)
                          group.first['word_id'] as String
                        else
                          "${group.first['word_id']} – ${group.last['word_id']}",
                        if ((group.first['note'] as String?)?.isNotEmpty ==
                            true)
                          group.first['note'] as String,
                      ].join(' · '),
                    ),
                    trailing: IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).deleteButtonTooltip,
                      onPressed: busy
                          ? null
                          : () =>
                                perform(() => channel.removeAnnotation(group)),
                      icon: const Icon(LucideIcons.undo2),
                    ),
                  ),
                if (repeats.isNotEmpty) ...[
                  const Divider(),
                  Text(
                    l.lessonComingBack,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final word in repeats)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: RecordWord(wordId: word, layout: s.mushafLayout),
                      title: Text(verseReference(l, word)),
                      onTap: () => perform(() async {
                        final p = QuranData.pageOf(word, s.mushafLayout);
                        if (p > 0) await channel.setPage(p);
                      }),
                    ),
                ],
              ],
            );
            void tools() => showMadrasaSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (c) => SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: ListenableBuilder(
                    listenable: channel,
                    builder: (_, _) => rangeTools(sheet: true),
                  ),
                ),
              ),
            );
            void minimise() {
              if (widget.onMinimise != null) {
                widget.onMinimise!();
              } else {
                Navigator.maybePop(context);
              }
            }

            final toolstrip = Material(
              color: context.colors.surface,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    if (wide)
                      TextButton.icon(
                        onPressed: minimise,
                        icon: const Icon(LucideIcons.arrowLeftDir),
                        label: Text(l.lessonWorkspace),
                      )
                    else
                      IconButton(
                        key: const ValueKey('lesson-minimise'),
                        tooltip: l.lessonWorkspace,
                        onPressed: minimise,
                        icon: const Icon(LucideIcons.chevronDown),
                      ),
                    if (wide) const Spacer(),
                    if (wide) leadingPage,
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: wide
                            ? CrossAxisAlignment.center
                            : CrossAxisAlignment.start,
                        children: [
                          Text(
                            pupil.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            wide ? l.lessonPage(page.page) : rangeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (wide) trailingPage,
                    if (wide) const Spacer(),
                    if (!wide) LessonTimer(start: s.startedAt),
                    if (!wide)
                      IconButton(
                        tooltip: l.lessonTools,
                        onPressed: tools,
                        icon: const Icon(LucideIcons.slidersHorizontal),
                      ),
                    if (wide) finishButton,
                  ],
                ),
              ),
            );
            final body = Column(
              children: [
                SizedBox(height: 56, child: toolstrip),
                const Divider(),
                if (selecting)
                  Text(first == null ? l.lessonTapStart : l.lessonTapEnd),
                Expanded(
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: reader),
                            const VerticalDivider(width: 1),
                            SizedBox(
                              width: (MediaQuery.sizeOf(context).width * .29)
                                  .clamp(300.0, 390.0),
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    ?call,
                                    ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: PupilAvatar(student: pupil),
                                      title: Text(pupil.fullName),
                                      subtitle: LessonTimer(start: s.startedAt),
                                    ),
                                    if (online) Row(children: mediaButtons()),
                                    const Divider(),
                                    rangeTools(sheet: false),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            if (call != null)
                              CompactCallHeader(
                                panel: call,
                                controls: mediaButtons(),
                              ),
                            Expanded(child: reader),
                            const Divider(),
                            Row(
                              children: [
                                leadingPage,
                                Expanded(child: Center(child: Text(marks))),
                                trailingPage,
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 8,
                                  ),
                                  child: finishButton,
                                ),
                              ],
                            ),
                          ],
                        ),
                ),
              ],
            );
            return CallbackShortcuts(
              bindings: {
                if (turn(1) != null)
                  const SingleActivator(LogicalKeyboardKey.arrowRight): turn(
                    1,
                  )!,
                if (turn(-1) != null)
                  const SingleActivator(LogicalKeyboardKey.arrowLeft): turn(
                    -1,
                  )!,
                if (online)
                  const SingleActivator(LogicalKeyboardKey.keyM):
                      media.toggleMic,
                const SingleActivator(LogicalKeyboardKey.escape): () {
                  if (selecting) {
                    selectRange();
                  } else {
                    minimise();
                  }
                },
              },
              child: Focus(
                focusNode: widget.keyboardFocus,
                autofocus: true,
                child: body,
              ),
            );
          },
        ),
      ),
    );
    return PopScope<void>(
      canPop:
          (isTeacher && widget.onMinimise != null) ||
          exiting ||
          channel.session?.endedAt != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(requestLeave());
      },
      child: screen,
    );
  }
}
