import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../data/repositories.dart';
import '../l10n/app_localizations.dart';
import '../core/theme.dart';
import '../core/reading_timer.dart';
import '../parent/family_updates.dart';
import '../lesson/lesson_screen.dart';
import '../hifz/hifz_lesson_parts.dart';
import '../profile/profile_screen.dart';
import '../quran/reader_screen.dart';
import '../register/register_screen.dart';
import '../register/needs_help_section.dart';
import 'onboarding.dart';
import 'parent_lock.dart';
import 'family_home.dart';
import 'directory_screen.dart';

final _homeProvider = FutureProvider.autoDispose
    .family<(Profile?, List<Student>), String>((ref, id) async {
      final db = Supabase.instance.client;
      final repo = PlatformRepositories(db);
      final profile = await repo.profileById(id);
      if (profile == null) return (null, <Student>[]);
      final pupils = profile.role == UserRole.teacher
          ? await repo.studentsForTeacher(id)
          : (await db
                    .from('students')
                    .select()
                    .order('full_name', ascending: true))
                .map(Student.fromJson)
                .toList();
      return (profile, pupils);
    });

class RoleHome extends ConsumerStatefulWidget {
  const RoleHome({super.key, required this.family});
  final bool family;
  @override
  ConsumerState<RoleHome> createState() => _HomeState();
}

class _HomeState extends ConsumerState<RoleHome> {
  final db = Supabase.instance.client;
  String? selection;
  void refresh() {
    final id = db.auth.currentUser?.id;
    if (id != null) ref.invalidate(_homeProvider(id));
  }

  Future<void> open(Widget screen) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final user = db.auth.currentUser;
    if (user == null) return const SizedBox();
    final data = ref.watch(_homeProvider(user.id));
    return data.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        body: Center(
          child: TextButton(onPressed: refresh, child: Text(l.retry)),
        ),
      ),
      data: (result) {
        final (profile, pupils) = result;
        if (profile == null) {
          return OnboardingForm(
            mode: widget.family ? SetupMode.invitation : SetupMode.provider,
            family: widget.family,
            onComplete: refresh,
          );
        }
        ParentLock.observeRole(
          context,
          user.id,
          profile.role == UserRole.parent,
        );
        final familyRole =
            profile.role == UserRole.parent || profile.role == UserRole.student;
        final allowed = familyRole == widget.family;
        if (allowed && familyRole) {
          return FamilyHome(profile: profile, pupils: pupils, onRefresh: refresh);
        }
        final current =
            pupils.where((p) => p.id == selection).firstOrNull ??
            pupils.firstOrNull;
        final label = switch (profile.role) {
          UserRole.admin => l.admin,
          UserRole.teacher => l.workspace,
          UserRole.student => l.student,
          UserRole.parent => l.parent,
        };
        final heading = switch (profile.role) {
          UserRole.student => l.record,
          UserRole.parent => l.children,
          _ => l.pupils,
        };
        Widget tools() => Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (!familyRole)
              OutlinedButton.icon(
                onPressed: () => open(
                  RegisterScreen(editable: profile.role == UserRole.teacher),
                ),
                icon: const Icon(Icons.event_available_outlined),
                label: Text(l.register),
              ),
            if (!familyRole)
              OutlinedButton.icon(
                onPressed: () =>
                    open(const OnboardingForm(mode: SetupMode.pupil)),
                icon: const Icon(Icons.person_add_alt),
                label: Text(l.invitePupil),
              ),
            if (profile.role == UserRole.admin ||
                profile.role == UserRole.parent)
              OutlinedButton(
                onPressed: () => open(DirectoryScreen(role: profile.role)),
                child: Text(
                  profile.role == UserRole.admin
                      ? l.joinRequests
                      : l.findMadrasa,
                ),
              ),
            if (profile.role == UserRole.admin)
              OutlinedButton(
                onPressed: () =>
                    open(const OnboardingForm(mode: SetupMode.staff)),
                child: Text(l.inviteStaff),
              ),
            if (profile.role == UserRole.parent)
              OutlinedButton(
                onPressed: () => open(
                  const OnboardingForm(
                    mode: SetupMode.invitation,
                    family: true,
                  ),
                ),
                child: Text(l.acceptInvite),
              ),
            OutlinedButton.icon(
              onPressed: () => open(const ReadingTimer(child: ReaderScreen())),
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(l.reader),
            ),
          ],
        );
        Widget roster({required bool wide}) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 16, 16),
              child: Text(
                heading,
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: wide ? 26 : 23,
                ),
              ),
            ),
            if (pupils.isEmpty)
              Padding(padding: const EdgeInsets.all(20), child: Text(l.empty)),
            for (final pupil in pupils)
              ListTile(
                selected: pupil.id == current?.id,
                selectedTileColor: context.colors.accentSoft,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 3,
                ),
                leading: CircleAvatar(
                  backgroundColor: context.colors.surface,
                  foregroundColor: context.colors.accent,
                  child: Text(pupil.fullName.characters.first),
                ),
                title: Text(pupil.fullName),
                subtitle: Text(switch (pupil.track) {
                  StudentTrack.hifz => l.hifz,
                  StudentTrack.reading => l.reading,
                  StudentTrack.both => l.both,
                }),
                trailing: const Icon(Icons.chevron_right, size: 18),
                onTap: () => setState(() => selection = pupil.id),
              ),
          ],
        );
        Widget pupilContent(Student pupil) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              pupil.fullName,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            if (pupil.track != StudentTrack.reading)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton(
                  onPressed: () => open(HifzToday(student: pupil)),
                  child: Text(l.hifz),
                ),
              ),
            if (profile.role == UserRole.teacher)
              LessonLauncher(student: pupil),
            if (familyRole)
              IncomingLessonBanner(
                key: ValueKey(('incoming', pupil.id)),
                studentId: pupil.id,
                role: profile.role,
              ),
            const SizedBox(height: 16),
            _TaskSummary(
              key: ValueKey(('tasks', pupil.id)),
              pupil: pupil,
              onOpen: () =>
                  open(ProfileScreen(student: pupil, role: profile.role)),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () =>
                    open(ProfileScreen(student: pupil, role: profile.role)),
                icon: const Icon(Icons.history),
                label: Text(l.progressTab),
              ),
            ),
            FamilyUpdates(student: pupil, role: profile.role),
            if (profile.role == UserRole.parent)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => open(TransferScreen(student: pupil)),
                  child: Text(l.manageTeachers),
                ),
              ),
            if (profile.role == UserRole.parent)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () async {
                    try {
                      final code = await db.rpc(
                        'child_device_code',
                        params: {'p_student': pupil.id},
                      );
                      if (context.mounted) {
                        await showShareCode(context, code, device: true);
                      }
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(l.failedAction)));
                      }
                    }
                  },
                  child: Text(l.deviceCode),
                ),
              ),
          ],
        );
        Widget detail({required bool wide}) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (current != null) pupilContent(current),
            const SizedBox(height: 28),
            if (!wide) tools(),
            if (profile.role == UserRole.teacher) ...[
              const SizedBox(height: 32),
              NeedsHelpSection(
                onStudentTap: (s) =>
                    open(ProfileScreen(student: s, role: profile.role)),
              ),
            ],
          ],
        );
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(Icons.menu_book_outlined),
                const SizedBox(width: 10),
                Text(
                  l.title,
                  style: const TextStyle(fontFamily: 'Georgia', fontSize: 25),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => db.auth.signOut(),
                child: Text(l.signOut),
              ),
            ],
          ),
          body: !allowed
              ? Center(child: Text(l.wrongApp))
              : SafeArea(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final wide = box.maxWidth >= 760;
                      final identity = Padding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            Text(
                              profile.fullName,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      );
                      if (wide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 245,
                              child: ColoredBox(
                                color: context.colors.surface2,
                                child: ListView(
                                  children: [
                                    identity,
                                    const Divider(),
                                    roster(wide: true),
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: tools(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Expanded(
                              child: ListView(
                                padding: const EdgeInsets.all(32),
                                children: [detail(wide: true)],
                              ),
                            ),
                          ],
                        );
                      }
                      return ListView(
                        children: [
                          identity,
                          if (pupils.length > 1 || !familyRole)
                            roster(wide: false)
                          else
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Text(
                                heading,
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                            child: detail(wide: false),
                          ),
                        ],
                      );
                    },
                  ),
                ),
        );
      },
    );
  }
}

class _TaskSummary extends StatefulWidget {
  final Student pupil;
  final VoidCallback onOpen;
  const _TaskSummary({super.key, required this.pupil, required this.onOpen});
  @override
  State<_TaskSummary> createState() => _TaskSummaryState();
}

class _TaskSummaryState extends State<_TaskSummary> {
  late final tasks = Supabase.instance.client
      .from('tasks')
      .stream(primaryKey: ['id'])
      .eq('student_id', widget.pupil.id)
      .order('due_date')
      .map((rows) => rows.where((r) => r['status'] == 'set').toList());
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Material(
      color: context.colors.accent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onOpen,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.bookmark_outline, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l.today,
                      style: const TextStyle(color: Colors.white, fontSize: 17),
                    ),
                  ),
                  const Icon(Icons.arrow_forward, color: Colors.white),
                ],
              ),
              const SizedBox(height: 18),
              StreamBuilder(
                stream: tasks,
                builder: (c, s) {
                  if (s.hasError) {
                    return Text(
                      l.unavailable,
                      style: const TextStyle(color: Colors.white),
                    );
                  }
                  if (!s.hasData) return const LinearProgressIndicator();
                  return Text(
                    s.requireData.isEmpty
                        ? l.noTask
                        : s.requireData
                              .map((t) => '${t["from_word"]} – ${t["to_word"]}')
                              .join('\n'),
                    style: const TextStyle(
                      fontSize: 26,
                      color: Colors.white,
                      fontFamily: 'Georgia',
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
