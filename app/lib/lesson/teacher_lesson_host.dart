import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/avatars.dart';
import '../core/shell/floating_nav_bar.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import 'call_panel.dart';
import 'lesson_screen.dart';

final finishedTeacherLessons = ValueNotifier<int>(0);

/// True while a running lesson is shown as the small bubble over the workspace,
/// so screens can keep their own floating buttons clear of it.
final dockedTeacherLesson = ValueNotifier<bool>(false);

/// A second navigator keeps the lesson, its Room and the workspace routes mounted
/// independently. Covering or uncovering the lesson never creates another Room.
class TeacherLessonHost extends StatefulWidget {
  const TeacherLessonHost({super.key, required this.child});
  final Widget child;
  static TeacherLessonHostState? of(BuildContext context) =>
      context.findAncestorStateOfType<TeacherLessonHostState>();
  @override
  State<TeacherLessonHost> createState() => TeacherLessonHostState();
}

class TeacherLessonHostState extends State<TeacherLessonHost>
    with WidgetsBindingObserver {
  final db = Supabase.instance.client;
  final media = LessonMediaControls();
  final navigator = GlobalKey<NavigatorState>();
  final keyboardFocus = FocusNode(debugLabel: 'Teacher lesson shortcuts');
  StreamSubscription<AuthState>? auth;
  LessonSession? session;
  Student? student;
  bool minimised = false;
  bool launching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    auth = db.auth.onAuthStateChange.listen((event) {
      if (session != null && session!.teacherId != event.session?.user.id) {
        close();
      }
    });
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    dockedTeacherLesson.value = session != null && minimised;
  }

  bool restore() {
    if (session == null) return false;
    if (minimised) {
      setState(() => minimised = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !minimised && session != null) {
          keyboardFocus.requestFocus();
        }
      });
    }
    return true;
  }

  void show(LessonSession row, Student pupil) {
    if (restore() || row.teacherId != db.auth.currentUser?.id) return;
    setState(() {
      session = row;
      student = pupil;
      minimised = false;
    });
  }

  void minimise() {
    if (session != null) setState(() => minimised = true);
  }

  void finish() {
    close();
    finishedTeacherLessons.value++;
  }

  void close() {
    if (mounted) {
      setState(() {
        session = null;
        student = null;
        minimised = false;
      });
    }
  }

  @override
  Future<bool> didPopRoute() async {
    if (session == null || minimised) return false;
    if (navigator.currentState?.canPop() == true) {
      await navigator.currentState!.maybePop();
    } else {
      minimise();
    }
    return true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    auth?.cancel();
    dockedTeacherLesson.value = false;
    keyboardFocus.dispose();
    media.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = session;
    return Overlay.wrap(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            excluding: live != null && !minimised,
            child: ExcludeFocus(
              excluding: live != null && !minimised,
              child: widget.child,
            ),
          ),
          if (live != null)
            Offstage(
              offstage: minimised,
              child: ExcludeFocus(
                excluding: minimised,
                child: Navigator(
                  key: navigator,
                  onGenerateRoute: (_) => MaterialPageRoute<void>(
                    builder: (_) => LessonScreen(
                      sessionId: live.id,
                      role: UserRole.teacher,
                      onMinimise: minimise,
                      onFinished: finish,
                      keyboardFocus: keyboardFocus,
                      media: media,
                    ),
                  ),
                ),
              ),
            ),
          if (live != null && minimised)
            PositionedDirectional(
              end: 16,
              // Phones keep the bubble above the floating navigation capsule.
              bottom: MediaQuery.sizeOf(context).width >= 840
                  ? MediaQuery.paddingOf(context).bottom + 24
                  : FloatingNavBar.clearance(context) + 12,
              child: SafeArea(
                top: false,
                bottom: false,
                child: Material(
                  color: context.colors.accent,
                  elevation: 6,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: IconTheme(
                    data: IconThemeData(color: context.colors.onAccent),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(
                          container: true,
                          button: true,
                          label: AppLocalizations.of(context)!.lessonReturn,
                          value: student!.fullName,
                          onTap: restore,
                          excludeSemantics: true,
                          child: InkWell(
                            key: const ValueKey('lesson-bubble'),
                            onTap: restore,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PupilAvatar(student: student!, size: 36),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        student!.fullName.split(' ').first,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: context.colors.onAccent,
                                        ),
                                      ),
                                      LessonTimer(
                                        start: live.startedAt,
                                        color: context.colors.onAccent,
                                      ),
                                    ],
                                  ),
                                  if (live.mode == LessonMode.online)
                                    Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        start: 12,
                                      ),
                                      child: ListenableBuilder(
                                        listenable: media,
                                        builder: (c, _) => ExcludeSemantics(
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              for (final height in [
                                                7.0,
                                                12.0,
                                                17.0,
                                                10.0,
                                              ])
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 1,
                                                      ),
                                                  child: Container(
                                                    width: 3,
                                                    height:
                                                        4 +
                                                        height *
                                                            media.pupilVolume
                                                                .clamp(0, 1),
                                                    decoration: BoxDecoration(
                                                      color: c.colors.onAccent,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            2,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (MediaQuery.sizeOf(context).width >= 840) ...[
                          if (live.mode == LessonMode.online)
                            ListenableBuilder(
                              listenable: media,
                              builder: (c, _) => IconButton(
                                tooltip: media.microphoneOn
                                    ? AppLocalizations.of(c)!.lessonMute
                                    : AppLocalizations.of(c)!.lessonUnmute,
                                onPressed: media.canMute
                                    ? media.toggleMic
                                    : null,
                                icon: Icon(
                                  media.microphoneOn
                                      ? LucideIcons.mic
                                      : LucideIcons.micOff,
                                ),
                              ),
                            ),
                          IconButton(
                            tooltip: AppLocalizations.of(context)!.lessonReturn,
                            onPressed: restore,
                            icon: const Icon(LucideIcons.maximize2),
                          ),
                        ],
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
}

class LessonTimer extends StatefulWidget {
  const LessonTimer({super.key, required this.start, this.color});
  final DateTime start;
  final Color? color;
  @override
  State<LessonTimer> createState() => _TimerState();
}

class _TimerState extends State<LessonTimer> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = DateTime.now()
        .difference(widget.start)
        .inSeconds
        .clamp(0, 99999999);
    return Text(
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
      style: TextStyle(color: widget.color, fontFeatures: MadrasaType.figures),
    );
  }
}
