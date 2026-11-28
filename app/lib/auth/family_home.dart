import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/avatars.dart';
import '../core/theme.dart';
import '../hifz/hifz_lesson_parts.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../parent/parent_home.dart';
import '../parent/update_store.dart';
import '../profile/profile_labels.dart';
import '../profile/profile_screen.dart';
import 'directory_screen.dart';
import 'onboarding.dart';
import 'student_home.dart';

class FamilyHome extends StatefulWidget {
  const FamilyHome({
    super.key,
    required this.profile,
    required this.pupils,
    required this.onRefresh,
  });
  final Profile profile;
  final List<Student> pupils;
  final VoidCallback onRefresh;
  @override
  State<FamilyHome> createState() => _FamilyHomeState();
}

class _FamilyHomeState extends State<FamilyHome> {
  String? chosen;
  int revision = 0;
  final db = Supabase.instance.client;
  final schools = <String, Future<String?>>{};
  bool get parent => widget.profile.role == UserRole.parent;
  Future<String?> school(String id) => schools.putIfAbsent(id, () async {
    final row = await db
        .from('organisations')
        .select('name')
        .eq('id', id)
        .maybeSingle();
    return row?['name'] as String?;
  });

  Future<void> open(Widget page) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) widget.onRefresh();
  }

  Future<void> options(Student? s) async {
    final l = AppLocalizations.of(context)!;
    final selection = await showMadrasaSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        Widget item(String key, IconData icon, String label) => ListTile(
          leading: Icon(icon),
          title: Text(label),
          onTap: () => Navigator.pop(context, key),
        );
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (parent)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: context.colors.accentSoft,
                      child: Text(
                        widget.profile.fullName
                            .trim()
                            .split(RegExp(r'\s+'))
                            .where((part) => part.isNotEmpty)
                            .take(2)
                            .map((n) => n.characters.first)
                            .join(),
                      ),
                    ),
                    title: Text(widget.profile.fullName),
                  ),
                item('reader', LucideIcons.bookOpen, l.reader),
                if (s != null) ...[
                  item('record', LucideIcons.history, l.progressTab),
                  if (s.track != StudentTrack.reading)
                    item('hifz', LucideIcons.bookmark, l.hifz),
                  if (!parent)
                    item('picture', LucideIcons.palette, l.choosePicture),
                  if (parent) ...[
                    item('activity', LucideIcons.timer, l.familyWeekly),
                    item('teacher', LucideIcons.users, l.manageTeachers),
                    item('device', LucideIcons.monitorSmartphone, l.deviceCode),
                  ],
                ],
                if (parent) ...[
                  item('directory', LucideIcons.search, l.findMadrasa),
                  item('invite', LucideIcons.mail, l.acceptInvite),
                ],
                item('signout', LucideIcons.logOut, l.signOut),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || selection == null) return;
    try {
      switch (selection) {
        case 'reader':
          await openReading(context, s?.mushafLayout ?? MushafLayout.madani15);
        case 'record':
          await open(ProfileScreen(student: s!, role: widget.profile.role));
        case 'hifz':
          await open(HifzToday(student: s!));
        case 'picture':
          if (await choosePupilPicture(context, s!) && mounted) {
            widget.onRefresh();
          }
        case 'teacher':
          await open(TransferScreen(student: s!));
        case 'directory':
          await open(const DirectoryScreen(role: UserRole.parent));
        case 'invite':
          await open(
            const OnboardingForm(mode: SetupMode.invitation, family: true),
          );
        case 'signout':
          await db.auth.signOut();
        case 'device':
          final code = await db.rpc(
            'child_device_code',
            params: {'p_student': s!.id},
          );
          if (mounted) await showShareCode(context, code, device: true);
        case 'activity':
          final facts = await FamilyUpdateStore(db).summary(s!.id);
          if (!mounted) return;
          final lesson = facts.lesson;
          await showMadrasaSheet<void>(
            context: context,
            builder: (context) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(LucideIcons.timer),
                    title: Text(l.familyWeekly),
                    subtitle: Text(
                      facts.seconds < 60
                          ? l.familySeconds(facts.seconds)
                          : l.minutesCount(facts.seconds ~/ 60),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(LucideIcons.calendarCheck),
                    title: Text(l.familyAttendance),
                    subtitle: Text(
                      lesson == null
                          ? l.familyNoAttendance
                          : '${attendanceLabel(l, lesson.attendance)} · ${localDay(context, lesson.startedAt)}',
                    ),
                  ),
                ],
              ),
            ),
          );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.failedAction)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final children = parent
        ? widget.pupils
        : widget.pupils.where((s) => s.profileId == widget.profile.id).toList();
    final s =
        children.where((s) => s.id == chosen).firstOrNull ??
        children.firstOrNull;
    final title =
        s?.fullName.trim().split(RegExp(r'\s+')).first ??
        widget.profile.fullName;
    final track = switch (s?.track) {
      StudentTrack.hifz => l.hifz,
      StudentTrack.reading => l.reading,
      StudentTrack.both => l.both,
      null => l.children,
    };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: RefreshIndicator(
              onRefresh: () async {
                setState(() => revision++);
                widget.onRefresh();
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(MadrasaSpace.xl),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (parent && s?.homeOrgId != null)
                              FutureBuilder<String?>(
                                future: school(s!.homeOrgId!),
                                builder: (context, snap) => Text(
                                  [track, ?snap.data].join(' · '),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              )
                            else
                              Text(
                                parent
                                    ? track
                                    : DateFormat.EEEE(
                                        l.localeName,
                                      ).format(DateTime.now()),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            if (parent && children.length > 1)
                              PopupMenuButton<String>(
                                tooltip: l.children,
                                onSelected: (id) => setState(() => chosen = id),
                                itemBuilder: (_) => [
                                  for (final child in children)
                                    PopupMenuItem(
                                      value: child.id,
                                      child: Text(child.fullName),
                                    ),
                                ],
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                  ),
                                  child: Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          title,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.headlineMedium,
                                        ),
                                      ),
                                      const Icon(LucideIcons.chevronDown),
                                    ],
                                  ),
                                ),
                              )
                            else
                              Text(
                                title,
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l.homeOptions,
                        onPressed: () => options(s),
                        icon: s == null
                            ? const Icon(LucideIcons.ellipsis)
                            : PupilAvatar(student: s, size: 48),
                      ),
                    ],
                  ),
                  const SizedBox(height: MadrasaSpace.xl),
                  if (s == null)
                    Text(l.empty)
                  else if (parent)
                    ParentHome(key: ValueKey((s.id, revision)), student: s)
                  else
                    StudentHome(key: ValueKey((s.id, revision)), student: s),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
