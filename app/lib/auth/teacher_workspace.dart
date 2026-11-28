import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/avatars.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../lesson/lesson_launcher.dart';
import '../lesson/teacher_lesson_host.dart';
import '../models/models.dart';
import '../parent/review_update.dart';
import '../parent/sent_update.dart';
import '../parent/update_store.dart';
import '../parent/update_templates.dart';
import '../profile/profile_labels.dart';
import '../profile/record_word.dart';
import '../profile/profile_screen.dart';
import '../quran/reader_screen.dart';
import '../quran/quran_data.dart';
import '../register/register_screen.dart';
import 'onboarding.dart';

part 'teacher_workspace_phone.dart';
part 'teacher_workspace_wide.dart';

enum _Section {
  today(LucideIcons.calendarDays),
  students(LucideIcons.users),
  classes(LucideIcons.graduationCap),
  calls(LucideIcons.phone),
  register(LucideIcons.calendarCheck),
  updates(LucideIcons.mail);

  const _Section(this.icon);
  final IconData icon;
  String nameFor(AppLocalizations l) => switch (this) {
    _Section.today => l.twToday,
    _Section.students => l.twStudents,
    _Section.classes => l.twClasses,
    _Section.calls => l.twCalls,
    _Section.register => l.register,
    _Section.updates => l.twUpdates,
  };
}

class TeacherWorkspace extends StatefulWidget {
  const TeacherWorkspace({
    super.key,
    required this.profile,
    required this.pupils,
    this.onRefresh,
  });
  final Profile profile;
  final List<Student> pupils;
  final VoidCallback? onRefresh;
  @override
  State<TeacherWorkspace> createState() => _TeacherState();
}

class _WorkspaceData {
  const _WorkspaceData(
    this.org,
    this.tasks,
    this.sessions,
    this.flags,
    this.updates,
  );
  final String? org;
  final List<StudentTask> tasks;
  final List<LessonSession> sessions;
  final List<Map<String, dynamic>> flags;
  final List<FamilyMessage> updates;
}

class _TeacherState extends State<TeacherWorkspace> {
  final db = Supabase.instance.client;
  late Future<_WorkspaceData> future = load();
  _Section tab = _Section.today;
  RealtimeChannel? channel;
  String? chosen, chosenUpdate;
  String search = '';
  bool sent = false, openingReview = false;
  AppLocalizations get l => AppLocalizations.of(context)!;
  bool get wide => MediaQuery.sizeOf(context).width >= 840;
  Student? pupil(String? id) =>
      widget.pupils.where((p) => p.id == id).firstOrNull;

  @override
  void initState() {
    super.initState();
    finishedTeacherLessons.addListener(reload);
    watchLessonChanges();
  }

  void watchLessonChanges() {
    final previous = channel;
    if (previous != null) unawaited(db.removeChannel(previous));
    final teacher = widget.profile.id;
    channel = db
        .channel('teacher-workspace-$teacher')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'sessions',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'teacher_id',
            value: teacher,
          ),
          callback: (event) {
            if (event.eventType == PostgresChangeEvent.insert ||
                event.newRecord['ended_at'] != null) {
              reload();
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'parent_messages',
          callback: (event) {
            if (mounted &&
                pupil(event.newRecord['student_id'] as String?) != null) {
              reload();
            }
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    finishedTeacherLessons.removeListener(reload);
    final active = channel;
    if (active != null) unawaited(db.removeChannel(active));
    super.dispose();
  }

  Future<_WorkspaceData> load() async {
    final ids = widget.pupils.map((p) => p.id).toList();
    final profile = widget.profile;
    final org = profile.orgId;
    await QuranData.load();
    final orgName = org == null
        ? null
        : (await db
                  .from('organisations')
                  .select('name')
                  .eq('id', org)
                  .maybeSingle())?['name']
              as String?;
    if (ids.isEmpty) return _WorkspaceData(orgName, [], [], [], []);
    final (tasks, sessions, flags, updates) = await (
      db
          .from('tasks')
          .select()
          .inFilter('student_id', ids)
          .eq('status', 'set')
          .order('due_date', ascending: true, nullsFirst: false)
          .order('created_at', ascending: true),
      db
          .from('sessions')
          .select()
          .eq('teacher_id', profile.id)
          .inFilter('student_id', ids)
          .order('started_at', ascending: false),
      db
          .from('needs_help')
          .select()
          .inFilter('id', ids)
          .order('repeated_word_count', ascending: false)
          .order('full_name', ascending: true)
          .limit(3),
      db
          .from('parent_messages')
          .select()
          .inFilter('student_id', ids)
          .order('created_at', ascending: false),
    ).wait;
    return _WorkspaceData(
      orgName,
      tasks.map(StudentTask.fromJson).toList(),
      sessions.map(LessonSession.fromJson).toList(),
      flags,
      updates.map(FamilyMessage.fromJson).toList(),
    );
  }

  @override
  void didUpdateWidget(TeacherWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.profile.id != oldWidget.profile.id) watchLessonChanges();
    if (widget.profile.id != oldWidget.profile.id ||
        widget.pupils.map((s) => s.id).join() !=
            oldWidget.pupils.map((s) => s.id).join()) {
      future = load();
    }
  }

  void reload() {
    if (mounted) {
      setState(() {
        future = load();
      });
    }
  }

  void nav(_Section dest) {
    setState(() {
      tab = dest;
      search = '';
      future = load();
    });
  }

  void filter(String value) => setState(() => search = value);
  void showSent(bool value) => setState(() {
    sent = value;
    chosenUpdate = null;
  });
  void selectUpdate(String id) => setState(() => chosenUpdate = id);
  Future<void> open(Widget screen) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
    reload();
  }

  Future<void> invite() async {
    await open(const OnboardingForm(mode: SetupMode.pupil));
    widget.onRefresh?.call();
  }

  Widget record(Student s, {bool embedded = false}) => ProfileScreen(
    key: ValueKey((s.id, finishedTeacherLessons.value)),
    student: s,
    role: UserRole.teacher,
    teacherWorkspace: true,
    embedded: embedded,
    onAssignmentChanged: widget.onRefresh,
  );
  void select(Student s) {
    if (wide) {
      setState(() {
        chosen = s.id;
        tab = _Section.students;
      });
    } else {
      open(record(s));
    }
  }

  Future<void> review(FamilyMessage item) async {
    final s = pupil(item.message.studentId);
    if (s == null || openingReview) return;
    openingReview = true;
    final store = FamilyUpdateStore(db);
    try {
      final facts = await store.facts(s, item.message.sessionId);
      if (!mounted) return;
      final approved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => ReviewUpdate(
            requestedLanguage: item.requestedLanguage,
            facts: facts,
            onApprove: (language, text) =>
                store.send(item.message.id, language, text),
          ),
        ),
      );
      if (approved == true && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.familySent)));
        reload();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.unavailable)));
      }
    } finally {
      openingReview = false;
    }
  }

  String trackName(StudentTrack value) => switch (value) {
    StudentTrack.hifz => l.hifz,
    StudentTrack.reading => l.reading,
    StudentTrack.both => l.both,
  };
  String taskLabel(StudentTask task) => passage(task.fromWord, task.toWord);
  String passage(String first, String last) {
    final from = first.split(':').map(int.parse).toList();
    final to = last.split(':').map(int.parse).toList();
    final surah = QuranData.surahs
        .where((s) => s.number == from.first)
        .firstOrNull;
    if (surah == null || from.first != to.first) {
      return '$first – $last';
    }
    return from[1] == to[1]
        ? l.familyVerse(surah.name, from[1].toString())
        : l.familyVerses(surah.name, from[1].toString(), to[1].toString());
  }

  String taskFor(_WorkspaceData d, Student s) {
    final t = d.tasks.where((t) => t.studentId == s.id).firstOrNull;
    return t == null ? trackName(s.track) : taskLabel(t);
  }

  int count(_Section section, _WorkspaceData d) => switch (section) {
    _Section.students => widget.pupils.length,
    _Section.calls =>
      d.sessions
          .where(
            (s) =>
                s.mode == LessonMode.online &&
                s.attendance == Attendance.absent,
          )
          .length,
    _Section.updates =>
      d.updates.where((m) => m.message.status == MessageStatus.draft).length,
    _ => 0,
  };
  @override
  Widget build(BuildContext context) => FutureBuilder<_WorkspaceData>(
    future: future,
    builder: (context, snap) {
      if (snap.hasError) {
        return Scaffold(
          body: Center(
            child: TextButton(onPressed: reload, child: Text(l.retry)),
          ),
        );
      }
      if (!snap.hasData) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return wide ? desktop(snap.requireData) : phone(snap.requireData);
    },
  );
}
