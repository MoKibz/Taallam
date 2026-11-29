import '../core/appearance.dart';
import '../core/side_notice.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/avatars.dart';
import '../core/profile_card.dart';
import '../core/shell/shell.dart';
import '../core/theme.dart';
import '../hifz/hifz_lesson_parts.dart';
import '../l10n/app_localizations.dart';
import '../l10n/family_marketplace_strings.dart';
import '../models/models.dart';
import '../parent/parent_home.dart';
import '../parent/leave_screen.dart';
import '../parent/update_store.dart';
import '../profile/profile_labels.dart';
import '../profile/profile_screen.dart';
import 'directory_screen.dart';
import 'onboarding.dart';
import 'student_home.dart';
import 'student_navigation.dart';
import '../lesson/lesson_launcher.dart';
import '../core/reading_timer.dart';
import '../quran/reader_screen.dart';
import '../quran/reading_preference.dart';
import '../quran/recap.dart';
import '../l10n/student_navigation_strings.dart';
import '../marketplace/marketplace_screen.dart';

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
  final editions = <String, Future<MushafLayout>>{};
  int revision = 0, parentTab = 0;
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
    final selection = await showMoreSheet<String>(
      context,
      header: ProfileCard(
        name: widget.profile.fullName,
        avatar: !parent && s != null
            ? PupilAvatar(student: s, size: 48)
            : ParentAvatar(name: widget.profile.fullName, size: 48),
      ),
      items: [
        if (parent) MoreItem('reader', LucideIcons.bookOpen, l.reader),
        if (s != null) ...[
          if (parent && s.track != StudentTrack.reading)
            MoreItem('hifz', LucideIcons.bookmark, l.hifz),
          if (!parent)
            MoreItem('picture', LucideIcons.palette, l.choosePicture),
          if (parent) ...[
            MoreItem('activity', LucideIcons.timer, l.familyWeekly),
            MoreItem('teacher', LucideIcons.users, l.manageTeachers),
            MoreItem('enrolment', LucideIcons.graduationCap, l.leaveTitle),
            MoreItem('device', LucideIcons.monitorSmartphone, l.deviceCode),
          ],
        ],
        if (parent) MoreItem('invite', LucideIcons.mail, l.acceptInvite),
        MoreItem('appearance', LucideIcons.swatchBook, l.appearanceTitle),
        MoreItem('signout', LucideIcons.logOut, l.signOut),
      ],
    );
    if (!mounted || selection == null) return;
    try {
      switch (selection) {
        case 'appearance':
          await chooseAppearance(context);
        case 'reader':
          await openReading(
            context,
            s?.mushafLayout ?? MushafLayout.madani15,
            studentId: s?.id,
          );
        case 'hifz':
          await open(HifzToday(student: s!));
        case 'picture':
          if (await choosePupilPicture(context, s!) && mounted) {
            widget.onRefresh();
          }
        case 'teacher':
          await open(TransferScreen(student: s!));
        case 'invite':
          await open(
            const OnboardingForm(mode: SetupMode.invitation, family: true),
          );
        case 'signout':
          await db.auth.signOut();
        case 'enrolment':
          await open(
            ParentLeaveScreen(
              studentId: s!.id,
              studentName: s.fullName,
              browsePage: (_) => DirectoryScreen(
                role: UserRole.parent,
                initialStudentId: s.id,
              ),
            ),
          );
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
        showSideNotice(context, l.failedAction);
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
    Widget header(String? caption) => ScreenHeader(
      title: title,
      caption: caption,
      avatar: s == null
          ? ParentAvatar(name: widget.profile.fullName)
          : PupilAvatar(student: s, size: 40),
      avatarTooltip: l.homeOptions,
      onAvatar: () => options(s),
      titleChoices: parent && children.length > 1
          ? [for (final child in children) (child.id, child.fullName)]
          : const [],
      titleChoicesTooltip: l.children,
      onTitleChoice: (id) => setState(() => chosen = id),
    );
    Widget marketplace() => ShellRow(
      leading: Icon(LucideIcons.store, color: context.colors.accent),
      title: FamilyMarketplaceStrings.of(context).title,
      trailing: const Icon(LucideIcons.chevronRight),
      onTap: () => open(
        DirectoryScreen(role: widget.profile.role, initialStudentId: s?.id),
      ),
    );
    if (!parent && s != null) {
      final pupil = s;
      return StudentNavigation(
        key: ValueKey(pupil.id),
        calls: (goHome) => IncomingLessonBanner(
          studentId: pupil.id,
          role: UserRole.student,
          onReturnHome: () {
            if (!mounted) return;
            goHome();
            setState(() => revision++);
          },
        ),
        home: (openProfile) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                ScreenHeader(
                  title: title,
                  avatar: PupilAvatar(student: pupil, size: 40),
                  onAvatar: openProfile,
                  avatarTooltip: l.profileDetails,
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      setState(() => revision++);
                      widget.onRefresh();
                    },
                    child: ListView(
                      key: PageStorageKey('home-${pupil.id}'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        StudentHome(key: ValueKey(revision), student: pupil),
                        if (pupil.track != StudentTrack.reading)
                          ListTile(
                            leading: const Icon(LucideIcons.bookmark),
                            title: Text(l.hifz),
                            onTap: () => open(HifzToday(student: pupil)),
                          ),
                        marketplace(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        reader: (visible) => FutureBuilder<MushafLayout>(
          future: editions.putIfAbsent(
            pupil.id,
            () => preferredReadingEdition(pupil.id, pupil.mushafLayout),
          ),
          builder: (context, snap) => !snap.hasData
              ? const Center(child: CircularProgressIndicator())
              : ReadingTimer(
                  visible: visible,
                  child: ReaderScreen(
                    layout: snap.requireData,
                    showPagePicker: true,
                    onLayoutChanged: (layout) =>
                        saveReadingEdition(pupil.id, layout),
                  ),
                ),
        ),
        recap: () => PupilRecap(
          load: () async => loadPupilRecap(
            pupil.id,
            await preferredReadingEdition(pupil.id, pupil.mushafLayout),
          ),
        ),
        profile: (visits) => ProfileScreen(
          student: pupil,
          role: UserRole.student,
          revision: visits,
          onSettings: () => options(pupil),
        ),
      );
    }
    final labels = StudentNavigationStrings.of(context);
    final tabs = [
      NavItem(icon: LucideIcons.house, label: labels.home),
      NavItem(icon: LucideIcons.chartNoAxesColumn, label: l.progressTab),
      NavItem(icon: LucideIcons.mail, label: labels.updates),
      NavItem(
        icon: LucideIcons.store,
        label: FamilyMarketplaceStrings.of(context).title,
      ),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 880;
    void selectTab(int tab) => setState(() => parentTab = tab);
    final content = switch (parentTab) {
      3 => MarketplaceScreen(
        key: ValueKey(s?.id),
        role: widget.profile.role,
        initialStudentId: s?.id,
        embedded: true,
      ),
      1 when s != null => ProfileScreen(
        key: ValueKey(s.id),
        student: s,
        role: UserRole.parent,
        embedded: true,
        onSettings: () => options(s),
        revision: revision,
      ),
      _ => RefreshIndicator(
        onRefresh: () async {
          setState(() => revision++);
          widget.onRefresh();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (s == null) ...[
              EmptyState(icon: LucideIcons.usersRound, title: l.empty),
              if (!parent) marketplace(),
            ] else
              ParentHome(
                key: ValueKey((s.id, revision, parentTab)),
                student: s,
                updatesOnly: parentTab == 2,
              ),
          ],
        ),
      ),
    };
    return PopScope(
      canPop: parentTab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) selectTab(0);
      },
      child: Scaffold(
        bottomNavigationBar: parent && !wide
            ? FloatingNavBar(
                items: tabs,
                selectedIndex: parentTab,
                onSelected: selectTab,
              )
            : null,
        body: SafeArea(
          bottom: false,
          child: Row(
            children: [
              if (parent && wide)
                SizedBox(
                  width: 178,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
                    child: Column(
                      children: [
                        for (final (index, item) in tabs.indexed)
                          RailItem(
                            icon: item.icon,
                            label: item.label,
                            selected: parentTab == index,
                            onTap: () => selectTab(index),
                          ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Column(
                      children: [
                        if (parent && s?.homeOrgId != null)
                          FutureBuilder<String?>(
                            future: school(s!.homeOrgId!),
                            builder: (context, snap) =>
                                header([track, ?snap.data].join(' · ')),
                          )
                        else
                          header(parent ? track : null),
                        if (parentTab != 0 && s != null)
                          IncomingLessonBanner(
                            studentId: s.id,
                            role: UserRole.parent,
                          ),
                        Expanded(child: content),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
