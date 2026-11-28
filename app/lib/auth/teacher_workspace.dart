import '../core/appearance.dart';
import '../core/side_notice.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/avatars.dart';
import '../core/profile_card.dart';
import '../core/shell/shell.dart';
import '../core/theme.dart';
import '../data/repositories.dart';
import '../data/schedule.dart';
import '../l10n/app_localizations.dart';
import '../l10n/provider_profile_strings.dart';
import '../marketplace/provider_editor.dart';
import '../l10n/teacher_tools_strings.dart';
import '../lesson/lesson_launcher.dart';
import '../lesson/teacher_lesson_host.dart';
import '../models/models.dart';
import '../parent/review_update.dart';
import '../parent/manual_parent_update.dart';
import '../l10n/teacher_action_strings.dart';
import '../parent/leave_screen.dart';
import '../parent/sent_update.dart';
import '../parent/update_store.dart';
import '../profile/profile_labels.dart';
import '../profile/record_word.dart';
import '../profile/profile_screen.dart';
import '../quran/reader_screen.dart';
import '../quran/quran_data.dart';
import '../quran/references.dart';
import '../register/register_screen.dart';
import 'onboarding.dart';
import 'directory_screen.dart';
import 'teacher_workspace_feature.dart';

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

/// The Students chips: every pupil, a learning track, or the needs-help list.
enum StudentFilter { all, reading, hifz, help, scheduled }

enum StudentSort { name, nextLesson, recentLesson }

/// Pupils whose name contains [query] and who fit [filter]. A pupil on both
/// tracks shows under Reading and Hifz; [flagged] holds the needs-help ids.
List<Student> filterPupils(
  List<Student> pupils, {
  String query = '',
  StudentFilter filter = StudentFilter.all,
  Set<String> flagged = const {},
  StudentSort sort = StudentSort.name,
  Map<String, DateTime> upcoming = const {},
  Map<String, DateTime> recent = const {},
}) {
  final q = query.trim().toLowerCase();
  final result = pupils.where((s) {
    if (!s.fullName.toLowerCase().contains(q)) return false;
    return switch (filter) {
      StudentFilter.all => true,
      StudentFilter.reading => s.track != StudentTrack.hifz,
      StudentFilter.hifz => s.track != StudentTrack.reading,
      StudentFilter.help => flagged.contains(s.id),
      StudentFilter.scheduled => upcoming.containsKey(s.id),
    };
  }).toList();
  result.sort((a, b) {
    if (sort != StudentSort.name) {
      final dates = sort == StudentSort.nextLesson ? upcoming : recent;
      final first = dates[a.id], second = dates[b.id];
      if (first == null && second != null) return 1;
      if (second == null && first != null) return -1;
      if (first != null && second != null) {
        final order = sort == StudentSort.nextLesson
            ? first.compareTo(second)
            : second.compareTo(first);
        if (order != 0) return order;
      }
    }
    final order = a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
    return order == 0 ? a.id.compareTo(b.id) : order;
  });
  return result;
}

/// The store returns newest first. Preserve that order in each pupil's timeline.
Map<String, List<FamilyMessage>> pupilUpdateThreads(
  Iterable<FamilyMessage> messages,
  MessageStatus status,
) {
  final threads = <String, List<FamilyMessage>>{};
  for (final item in messages) {
    if (item.message.status == status) {
      (threads[item.message.studentId] ??= []).add(item);
    }
  }
  return threads;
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
    this.individual,
    this.tasks,
    this.sessions,
    this.flags,
    this.updates,
    this.nextLessons,
  );
  final String? org;
  final bool individual;
  final List<StudentTask> tasks;
  final List<LessonSession> sessions;
  final List<Map<String, dynamic>> flags;
  final List<FamilyMessage> updates;

  /// Each pupil's next appointment that has not become a call yet.
  final Map<String, DateTime> nextLessons;
}

class _TeacherState extends State<TeacherWorkspace>
    with WidgetsBindingObserver {
  final db = Supabase.instance.client;
  late Future<_WorkspaceData> future = load();
  _Section tab = _Section.today;
  RealtimeChannel? channel;
  Timer? fallback, debounce;
  int registerRevision = 0;
  String? chosen, chosenUpdate;
  String search = '';
  StudentSort studentSort = StudentSort.name;
  StudentFilter studentFilter = StudentFilter.all;
  bool sent = false, openingReview = false, toolsExpanded = false;
  AppLocalizations get l => AppLocalizations.of(context)!;
  bool get wide => MediaQuery.sizeOf(context).width >= 840;
  Student? pupil(String? id) =>
      widget.pupils.where((p) => p.id == id).firstOrNull;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    fallback = Timer.periodic(const Duration(seconds: 45), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        refreshRoster();
      }
    });
    finishedTeacherLessons.addListener(reload);
    watchLessonChanges();
  }

  void refreshRoster() {
    widget.onRefresh?.call();
    reload();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) refreshRoster();
  }

  void scheduleReload() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 220), reload);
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
          callback: (_) => scheduleReload(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'tasks',
          callback: (_) => scheduleReload(),
        );
    for (final table in FamilyUpdateStore.tables) {
      channel!.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => scheduleReload(),
      );
    }
    channel!.subscribe();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    fallback?.cancel();
    debounce?.cancel();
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
    final organisation = org == null
        ? null
        : await db
              .from('organisations')
              .select('name,kind')
              .eq('id', org)
              .maybeSingle();
    final orgName = organisation?['name'] as String?;
    final individual = organisation?['kind'] == 'individual';
    if (ids.isEmpty) {
      return _WorkspaceData(orgName, individual, [], [], [], [], {});
    }
    final (tasks, sessions, flags, updates, next) = await (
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
          .order('full_name', ascending: true),
      FamilyUpdateStore(db).allFor(ids),
      PlatformRepositories(db).nextLessons(ids),
    ).wait;
    return _WorkspaceData(
      orgName,
      individual,
      tasks.map(StudentTask.fromJson).toList(),
      sessions.map(LessonSession.fromJson).toList(),
      flags,
      updates,
      next,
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
        registerRevision++;
        future = load();
      });
    }
  }

  void nav(_Section dest) {
    setState(() {
      tab = dest;
      if (dest == _Section.updates) chosenUpdate = null;
      future = load();
    });
  }

  void filter(String value) => setState(() => search = value);
  void filterStudents(StudentFilter value) =>
      setState(() => studentFilter = value);

  /// Pupils matching the search box and the chosen chip.
  List<Student> visiblePupils(_WorkspaceData d) {
    final recent = <String, DateTime>{};
    for (final lesson in d.sessions) {
      if (lesson.endedAt != null) {
        recent.putIfAbsent(lesson.studentId, () => lesson.startedAt);
      }
    }
    return filterPupils(
      widget.pupils,
      query: search,
      filter: studentFilter,
      flagged: {for (final f in d.flags) f['id'] as String},
      sort: studentSort,
      upcoming: d.nextLessons,
      recent: recent,
    );
  }

  void sortPupils(StudentSort value) => setState(() => studentSort = value);

  Widget studentChips({EdgeInsetsGeometry? padding}) => ChipRow<StudentFilter>(
    padding: padding ?? const EdgeInsets.symmetric(horizontal: MadrasaSpace.lg),
    selected: studentFilter,
    onSelected: filterStudents,
    items: [
      ChipItem(StudentFilter.all, l.shellAll),
      ChipItem(StudentFilter.reading, l.reading),
      ChipItem(StudentFilter.hifz, l.hifz),
      ChipItem(StudentFilter.help, l.needsHelp),
      ChipItem(
        StudentFilter.scheduled,
        TeacherToolsStrings.of(context).scheduled,
      ),
    ],
  );

  Widget updateChips(_WorkspaceData d, {EdgeInsetsGeometry? padding}) =>
      ChipRow<bool>(
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: MadrasaSpace.lg),
        selected: sent,
        onSelected: showSent,
        items: [
          ChipItem(false, l.twDrafts, count: count(_Section.updates, d)),
          ChipItem(true, l.twSent),
        ],
      );

  String? get photo =>
      db.auth.currentUser?.userMetadata?['avatar_url'] as String?;

  String? get teacherPicture =>
      db.auth.currentUser?.userMetadata?['workspace_picture'] as String?;

  Future<void> changeTeacherPicture() async {
    final next = await chooseAccountPicture(
      context,
      teacherPicture ?? (photo == null ? 'boat' : null),
    );
    if (next == null || !mounted) return;
    try {
      await db.auth.updateUser(
        UserAttributes(data: {'workspace_picture': next}),
      );
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        showSideNotice(context, l.failedAction);
      }
    }
  }

  /// Everything outside the main tabs, in one grid. Wide screens already show
  /// the sections in the sidebar, so only the other actions are listed there.
  List<MoreItem<String>> classroomTools(_WorkspaceData d) => [
    if (d.individual)
      MoreItem(
        'provider',
        LucideIcons.store,
        ProviderProfileStrings.of(context).edit,
      ),
    MoreItem('joinRequests', LucideIcons.userPlus, l.joinRequests),
    MoreItem('departures', LucideIcons.doorOpen, l.leaveQueue),
    MoreItem('reader', LucideIcons.bookOpen, l.reader),
  ];

  void toggleTools() => setState(() => toolsExpanded = !toolsExpanded);

  Future<void> showMore(_WorkspaceData d) async {
    final choice = await showMoreSheet<String>(
      context,
      header: ProfileCard(
        name: widget.profile.fullName,
        detail: d.org,
        avatar: TeacherAvatar(
          name: widget.profile.fullName,
          photoUrl: photo,
          picture: teacherPicture,
          size: 48,
        ),
      ),
      items: [
        if (!wide)
          for (final t in [_Section.classes, _Section.calls])
            MoreItem(t.name, t.icon, t.nameFor(l)),
        if (!wide) ...classroomTools(d),
        MoreItem('picture', LucideIcons.image, l.choosePicture),
        MoreItem('appearance', LucideIcons.swatchBook, l.appearanceTitle),
        MoreItem('signout', LucideIcons.logOut, l.signOut),
      ],
    );
    if (!mounted || choice == null) return;
    await openTool(choice);
  }

  Future<void> openTool(String choice) async {
    switch (choice) {
      case 'appearance':
        await chooseAppearance(context);
      case 'provider':
        try {
          final rows = await db.rpc('my_provider_profile') as List;
          if (!mounted) return;
          if (rows.isEmpty) throw StateError('Missing provider profile');
          await open(
            ProviderEditorScreen(
              client: db,
              profile: Map<String, dynamic>.from(rows.single as Map),
            ),
          );
        } catch (_) {
          if (mounted) showSideNotice(context, l.failedAction);
        }
      case 'joinRequests':
        await open(const DirectoryScreen(role: UserRole.teacher));
      case 'departures':
        await open(const PendingLeavesScreen());
      case 'reader':
        await open(const ReaderScreen());
      case 'picture':
        await changeTeacherPicture();
      case 'signout':
        await db.auth.signOut();
      default:
        nav(_Section.values.byName(choice));
    }
  }

  void showSent(bool value) => setState(() {
    sent = value;
    chosenUpdate = null;
  });
  void selectUpdate(String? id) => setState(() => chosenUpdate = id);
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

  Future<void> compose({Student? student, ParentMessage? existing}) async {
    final result = await openManualUpdate(
      context,
      FamilyUpdateStore(db),
      widget.pupils,
      initialPupil: student,
      existing: existing,
    );
    if (!mounted || result == null) return;
    showSideNotice(
      context,
      result == UpdateOutcome.sent
          ? l.familySent
          : TeacherActionStrings.of(context).saved,
    );
    setState(() {
      sent = result == UpdateOutcome.sent;
      chosenUpdate = student?.id;
    });
    reload();
  }

  Future<void> discard(FamilyMessage item) async {
    try {
      if (await discardUpdate(
            context,
            FamilyUpdateStore(db),
            item.message.id,
          ) &&
          mounted) {
        reload();
      }
    } catch (_) {
      if (mounted) showSideNotice(context, l.failedAction);
    }
  }

  Future<void> review(FamilyMessage item) async {
    final s = pupil(item.message.studentId);
    if (s == null || openingReview) return;
    final session = item.message.sessionId;
    if (session == null) {
      await compose(student: s, existing: item.message);
      return;
    }
    openingReview = true;
    final store = FamilyUpdateStore(db);
    try {
      final guardians = await store.guardianNames(s.id);
      if (!mounted) return;
      final outcome = await Navigator.of(context).push<LessonUpdateOutcome>(
        MaterialPageRoute(
          builder: (_) => ReviewUpdate(
            initialLanguage: item.message.contentOrigin == 'legacy_generated'
                ? item.requestedLanguage
                : item.message.language,
            initialBody: item.message.contentOrigin == 'legacy_generated'
                ? ''
                : item.message.body,
            initialSimple: item.message.contentOrigin == 'legacy_generated'
                ? ''
                : item.message.bodySimple ?? '',
            pupilName: s.fullName,
            linkedGuardians: guardians,
            onSaveDraft: (language, text) =>
                store.saveLessonDraft(item.message.id, language, text),
            onApprove: (language, text) =>
                store.send(item.message.id, language, text),
          ),
        ),
      );
      if (outcome != null && mounted) {
        showSideNotice(
          context,
          outcome == LessonUpdateOutcome.sent
              ? l.familySent
              : TeacherActionStrings.of(context).saved,
        );
        reload();
      }
    } catch (_) {
      if (mounted) {
        showSideNotice(context, l.unavailable);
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
  String passage(String first, String last) => rangeReference(l, first, last);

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
