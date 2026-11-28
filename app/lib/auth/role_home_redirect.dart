import '../marketplace/provider_editor.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../data/repositories.dart';
import '../l10n/app_localizations.dart';
import '../core/theme.dart';
import '../core/reading_timer.dart';
import 'family_home.dart';
import 'teacher_workspace.dart';
import '../core/avatars.dart';
import '../core/shell/shell.dart';
import '../profile/profile_screen.dart';
import '../quran/reader_screen.dart';
import '../register/register_screen.dart';
import 'onboarding.dart';
import 'parent_lock.dart';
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
        if (!allowed) {
          return Scaffold(
            appBar: AppBar(
              actions: [
                TextButton(onPressed: db.auth.signOut, child: Text(l.signOut)),
              ],
            ),
            body: Center(child: Text(l.wrongApp)),
          );
        }
        if (familyRole) {
          return FamilyHome(
            profile: profile,
            pupils: pupils,
            onRefresh: refresh,
          );
        }
        if (profile.role == UserRole.teacher) {
          return TeacherWorkspace(
            profile: profile,
            pupils: pupils,
            onRefresh: refresh,
          );
        }
        return _adminHome(profile, pupils);
      },
    );
  }

  Widget _adminHome(Profile profile, List<Student> pupils) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                MadrasaSpace.lg,
                0,
                MadrasaSpace.lg,
                MadrasaSpace.xl,
              ),
              children: [
                ScreenHeader(
                  title: l.workspace,
                  caption: '${l.admin} · ${profile.fullName}',
                  avatar: ParentAvatar(name: profile.fullName),
                  padding: const EdgeInsetsDirectional.only(
                    top: MadrasaSpace.md,
                    bottom: MadrasaSpace.lg,
                  ),
                  actions: [
                    HeaderAction(
                      icon: LucideIcons.logOut,
                      tooltip: l.signOut,
                      onPressed: db.auth.signOut,
                    ),
                  ],
                ),
                Wrap(
                  spacing: MadrasaSpace.sm,
                  runSpacing: MadrasaSpace.sm,
                  children: [
                    ProviderEditorLink(client: db),
                    FilledButton.icon(
                      onPressed: () =>
                          open(const OnboardingForm(mode: SetupMode.pupil)),
                      icon: const Icon(LucideIcons.userPlus),
                      label: Text(l.invitePupil),
                    ),
                    OutlinedButton(
                      onPressed: () =>
                          open(const OnboardingForm(mode: SetupMode.staff)),
                      child: Text(l.inviteStaff),
                    ),
                    OutlinedButton(
                      onPressed: () =>
                          open(const DirectoryScreen(role: UserRole.admin)),
                      child: Text(l.joinRequests),
                    ),
                    OutlinedButton(
                      onPressed: () =>
                          open(const RegisterScreen(editable: false)),
                      child: Text(l.register),
                    ),
                    OutlinedButton(
                      onPressed: () =>
                          open(const ReadingTimer(child: ReaderScreen())),
                      child: Text(l.reader),
                    ),
                  ],
                ),
                const SizedBox(height: MadrasaSpace.xxl),
                Text(l.pupils, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: MadrasaSpace.sm),
                if (pupils.isEmpty)
                  EmptyState(icon: LucideIcons.usersRound, title: l.empty),
                for (final pupil in pupils)
                  ShellRow(
                    leading: PupilAvatar(student: pupil),
                    title: pupil.fullName,
                    onTap: () => open(
                      ProfileScreen(student: pupil, role: UserRole.admin),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
