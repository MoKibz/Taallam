import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../quran/quran_data.dart';
import 'lesson_screen.dart';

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
    final l = AppLocalizations.of(context)!;
    try {
      final client = Supabase.instance.client;
      final teacher = client.auth.currentUser!.id;
      final pupil = widget.student;
      final mode = online ? 'online' : 'in_person';
      Future<String?> activeLesson() async {
        final rows = await client
            .from('sessions')
            .select('id')
            .eq('student_id', pupil.id)
            .eq('teacher_id', teacher)
            .eq('mode', mode)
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
          if (!mounted) return;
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
        final start = task?['from_word'] as String?;
        final foundPage = start == null
            ? 0
            : QuranData.pageOf(start, pupil.mushafLayout);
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
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LessonScreen(sessionId: id, role: UserRole.teacher),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.lessonJoinError)));
      }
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
          icon: const Icon(Icons.call),
          label: Text(l.lessonCall),
        ),
        OutlinedButton.icon(
          onPressed: busy ? null : () => start(false),
          icon: const Icon(Icons.menu_book),
          label: Text(l.lessonInPerson),
        ),
      ],
    );
  }
}

class IncomingLessonBanner extends StatefulWidget {
  const IncomingLessonBanner({
    super.key,
    required this.studentId,
    required this.role,
    this.idle,
  });
  final String studentId;
  final Widget? idle;
  final UserRole role;
  @override
  State<IncomingLessonBanner> createState() => _IncomingState();
}

class _IncomingState extends State<IncomingLessonBanner> {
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
    watch();
    timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          (ringing != null || ModalRoute.of(context)?.isCurrent == true)) {
        unawaited(refresh());
      }
    });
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
          .select('id,joined_at')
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
          builder: (_) => LessonScreen(sessionId: id, role: widget.role),
        ),
      );
    } finally {
      openId = null;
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
    final l = AppLocalizations.of(context)!;
    await SystemSound.play(SystemSoundType.alert);
    if (!mounted || active?['id'] != id || active?['joined_at'] != null) return;
    final dialog = DialogRoute<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.phone_in_talk),
        title: Text(l.lessonIncoming),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.lessonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.lessonAnswer),
          ),
        ],
      ),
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
      leading: const Icon(Icons.phone_in_talk),
      title: Text(incoming ? l.lessonIncoming : l.lessonActive),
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
