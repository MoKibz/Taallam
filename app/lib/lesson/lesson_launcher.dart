import '../core/side_notice.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../quran/quran_data.dart';
import 'lesson_screen.dart';
import 'pupil_call_alerts.dart';
import 'teacher_lesson_host.dart';
import '../core/avatars.dart';
import '../core/theme.dart';

class LessonLauncher extends StatefulWidget {
  const LessonLauncher({super.key, required this.student});
  final Student student;
  @override
  State<LessonLauncher> createState() => _LessonLauncherState();
}

class _LessonLauncherState extends State<LessonLauncher> {
  bool busy = false;
  Future<void> start(bool online) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await startTeacherLesson(context, widget.student, online: online);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        FilledButton.icon(
          onPressed: busy ? null : () => start(true),
          icon: const Icon(LucideIcons.phone),
          label: Text(l.lessonCall),
        ),
        OutlinedButton.icon(
          onPressed: busy ? null : () => start(false),
          icon: const Icon(LucideIcons.bookOpen),
          label: Text(l.lessonInPerson),
        ),
      ],
    );
  }
}

Future<void> startTeacherLesson(
  BuildContext context,
  Student pupil, {
  required bool online,
}) async {
  final host = TeacherLessonHost.of(context);
  if (host?.restore() == true || host?.launching == true) return;
  if (host != null) host.launching = true;
  final l = AppLocalizations.of(context)!;
  try {
    final client = Supabase.instance.client;
    final teacher = client.auth.currentUser!.id;
    final mode = online ? 'online' : 'in_person';
    Future<String?> activeLesson() async {
      final rows = await client
          .from('sessions')
          .select('id')
          .eq('teacher_id', teacher)
          .isFilter('ended_at', null)
          .order('started_at', ascending: false)
          .limit(1);
      return rows.firstOrNull?['id'] as String?;
    }

    final active = await activeLesson();
    String id;
    if (active != null) {
      id = active;
    } else {
      var track = pupil.track == StudentTrack.hifz ? 'hifz' : 'reading';
      if (pupil.track == StudentTrack.both) {
        if (!context.mounted) return;
        final selection = await showDialog<String>(
          context: context,
          builder: (c) => SimpleDialog(
            title: Text(l.lessonPickTrack),
            children: [
              SimpleDialogOption(
                onPressed: () => Navigator.pop(c, 'reading'),
                child: Text(l.reading),
              ),
              SimpleDialogOption(
                onPressed: () => Navigator.pop(c, 'hifz'),
                child: Text(l.hifz),
              ),
            ],
          ),
        );
        if (selection == null) return;
        track = selection;
      }
      final assignment = await client
          .from('assignments')
          .select('org_id')
          .eq('student_id', pupil.id)
          .eq('teacher_id', teacher)
          .isFilter('ended_at', null)
          .single();
      final tasks = await client
          .from('tasks')
          .select('kind,from_word,to_word')
          .eq('student_id', pupil.id)
          .eq('status', 'set')
          .order('due_date')
          .order('created_at');
      final relevant = tasks.where(
        (t) =>
            track == 'hifz' ? t['kind'] != 'reading' : t['kind'] == 'reading',
      );
      final task =
          relevant.where((t) => t['kind'] == 'sabak').firstOrNull ??
          relevant.firstOrNull;
      await QuranData.load();
      final settings = await client
          .from('students')
          .select('mushaf_layout')
          .eq('id', pupil.id)
          .single();
      final layout = MushafLayout.values.byName(
        settings['mushaf_layout'] as String,
      );
      final start = task?['from_word'] as String?;
      final foundPage = start == null ? 0 : QuranData.pageOf(start, layout);
      try {
        final row = await client
            .from('sessions')
            .insert({
              'student_id': pupil.id,
              'teacher_id': teacher,
              'org_id': assignment['org_id'],
              'mode': mode,
              'track': track,
              'attendance': online ? null : 'present',
              'from_word': start,
              'to_word': task?['to_word'],
              'mushaf_layout': layout.name,
              'current_page': foundPage == 0 ? 1 : foundPage,
            })
            .select('id')
            .single();
        id = row['id'] as String;
      } on PostgrestException catch (error) {
        if (error.code != '23505') rethrow;
        final winner = await activeLesson();
        if (winner == null) rethrow;
        id = winner;
      }
    }
    if (host != null && host.mounted) {
      final session = LessonSession.fromJson(
        await client.from('sessions').select().eq('id', id).single(),
      );
      if (session.endedAt != null) return;
      final activePupil = session.studentId == pupil.id
          ? pupil
          : Student.fromJson(
              await client
                  .from('students')
                  .select()
                  .eq('id', session.studentId)
                  .single(),
            );
      if (host.mounted) host.show(session, activePupil);
    } else if (context.mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LessonScreen(sessionId: id, role: UserRole.teacher),
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      showSideNotice(context, l.lessonJoinError);
    }
  } finally {
    if (host != null) host.launching = false;
  }
}

class IncomingLessonBanner extends StatefulWidget {
  const IncomingLessonBanner({
    super.key,
    required this.studentId,
    required this.role,
    this.idle,
    this.onReturnHome,
  });
  final String studentId;
  final Widget? idle;
  final VoidCallback? onReturnHome;
  final UserRole role;
  @override
  State<IncomingLessonBanner> createState() => _IncomingState();
}

class _IncomingState extends State<IncomingLessonBanner>
    with WidgetsBindingObserver {
  PupilCallAlerts? alerts;
  final client = Supabase.instance.client;
  final announced = <String>{};
  RealtimeChannel? channel;
  Timer? timer;
  Map<String, dynamic>? active;
  String? openId;
  DialogRoute<bool>? ringing;
  int revision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.role == UserRole.student) {
      alerts = PupilCallAlerts(client);
      unawaited(alerts!.register());
    }
    watch();
    timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          (ringing != null || ModalRoute.of(context)?.isCurrent == true)) {
        unawaited(refresh());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refresh());
      if (alerts != null) unawaited(alerts!.register());
    }
  }

  void watch() {
    final student = widget.studentId;
    channel = client
        .channel('incoming-lesson:$student')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sessions',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'student_id',
            value: student,
          ),
          callback: (_) => unawaited(refresh()),
        )
        .subscribe((status, _) {
          if (mounted &&
              widget.studentId == student &&
              status == RealtimeSubscribeStatus.subscribed) {
            unawaited(refresh());
          }
        });
    unawaited(refresh());
  }

  Future<void> refresh() async {
    if (!mounted) return;
    final request = ++revision;
    try {
      final row = await client
          .from('sessions')
          .select('id,joined_at,teacher_id')
          .eq('student_id', widget.studentId)
          .eq('mode', 'online')
          .isFilter('ended_at', null)
          .order('started_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (!mounted ||
          request != revision ||
          (active?['id'] == row?['id'] &&
              active?['joined_at'] == row?['joined_at'])) {
        return;
      }
      if (row?['id'] != active?['id'] || row?['joined_at'] != null) {
        dismissRing();
      }
      setState(() => active = row);
    } on Exception {
      // Realtime reconnection and the foreground check both retry the lookup.
    }
  }

  @override
  void didUpdateWidget(covariant IncomingLessonBanner old) {
    super.didUpdateWidget(old);
    if (old.studentId != widget.studentId) {
      unawaited(client.removeChannel(channel!));
      dismissRing();
      active = null;
      announced.clear();
      watch();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    alerts?.dispose();
    timer?.cancel();
    dismissRing();
    unawaited(client.removeChannel(channel!));
    super.dispose();
  }

  Future<void> enter(String id) async {
    if (openId != null || !mounted || active?['id'] != id) return;
    openId = id;
    try {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LessonScreen(
            sessionId: id,
            role: widget.role,
            onReturnHome: widget.onReturnHome,
          ),
        ),
      );
    } finally {
      openId = null;
      if (mounted) unawaited(refresh());
    }
  }

  void dismissRing() {
    final route = ringing;
    ringing = null;
    if (route == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive) route.navigator?.removeRoute(route);
    });
  }

  Future<void> ring(String id) async {
    if (!mounted || openId != null) {
      return;
    }
    await HapticFeedback.heavyImpact();
    await SystemSound.play(SystemSoundType.alert);
    if (!mounted || active?['id'] != id || active?['joined_at'] != null) return;
    final pupil = widget.studentId;
    final teacher = active!['teacher_id'] as String;
    final dialog = DialogRoute<bool>(
      context: context,
      builder: (c) => _IncomingCall(studentId: pupil, teacherId: teacher),
    );
    ringing = dialog;
    final answered = await Navigator.of(
      context,
      rootNavigator: true,
    ).push(dialog);
    if (ringing == dialog) ringing = null;
    if (answered == true && mounted) await enter(id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final row = active;
    if (row == null) return widget.idle ?? const SizedBox.shrink();
    final id = row['id'] as String;
    final incoming =
        widget.role == UserRole.student && row['joined_at'] == null;
    if (incoming && announced.add(id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => ring(id));
    }
    return ListTile(
      leading: const Icon(LucideIcons.phoneCall),
      title: Text(
        widget.role == UserRole.parent
            ? l.lessonCallNow
            : incoming
            ? l.lessonIncoming
            : l.lessonActive,
      ),
      trailing: TextButton(
        onPressed: () => enter(id),
        child: Text(
          widget.role == UserRole.parent
              ? l.lessonListen
              : incoming
              ? l.lessonAnswer
              : l.lessonRejoin,
        ),
      ),
    );
  }
}

Future<String?> lessonTeacherName(String student, String teacher) async {
  final db = Supabase.instance.client;
  final (assignments, contacts) = await (
    db
        .from('assignments')
        .select('id')
        .eq('student_id', student)
        .eq('teacher_id', teacher)
        .isFilter('ended_at', null)
        .limit(1),
    db.rpc<List<Map<String, dynamic>>>(
      'student_contacts',
      params: {'p_student': student},
    ),
  ).wait;
  final assignment = assignments.firstOrNull?['id'];
  return contacts
          .where(
            (r) => r['role'] == 'teacher' && r['assignment_id'] == assignment,
          )
          .firstOrNull?['full_name']
      as String?;
}

class _IncomingCall extends StatefulWidget {
  const _IncomingCall({required this.studentId, required this.teacherId});
  final String studentId, teacherId;
  @override
  State<_IncomingCall> createState() => _IncomingCallState();
}

class _IncomingCallState extends State<_IncomingCall> {
  late final name = lessonTeacherName(widget.studentId, widget.teacherId);
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Dialog.fullscreen(
      backgroundColor: context.colors.callBackground,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Spacer(),
              FutureBuilder(
                future: name,
                builder: (c, s) => Column(
                  children: [
                    _RingingAvatar(name: s.data ?? l.teacher),
                    const SizedBox(height: 24),
                    Text(
                      s.data ?? l.teacher,
                      style: Theme.of(c).textTheme.headlineLarge?.copyWith(
                        color: context.colors.callForeground,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.lessonIncoming,
                      style: TextStyle(color: context.colors.callForeground),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon: const Icon(LucideIcons.phone),
                label: Text(l.lessonAnswer),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                style: TextButton.styleFrom(
                  foregroundColor: context.colors.callForeground,
                ),
                child: Text(l.lessonNotNow),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingingAvatar extends StatelessWidget {
  const _RingingAvatar({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final avatar = TeacherAvatar(name: name, size: 96);
    final quiet = MediaQuery.disableAnimationsOf(context);
    return SizedBox.square(
      dimension: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!quiet)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 3),
              duration: MadrasaMotion.incomingPulse * 3,
              builder: (context, cycles, child) {
                final half = 1 - (2 * (cycles % 1) - 1).abs();
                return Opacity(
                  opacity: .7 * Curves.easeInOut.transform(half),
                  child: child,
                );
              },
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: context.colors.callForeground,
                    width: 2,
                  ),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          avatar,
        ],
      ),
    );
  }
}
