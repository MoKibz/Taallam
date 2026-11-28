part of 'teacher_workspace.dart';

extension _TeacherPhone on _TeacherState {
  Widget phone(_WorkspaceData d) {
    const tabs = [_Section.today, _Section.students, _Section.updates];
    return Scaffold(
      appBar: tab == _Section.today
          ? null
          : AppBar(title: Text(tab.nameFor(l)), actions: [more()]),
      body: SafeArea(
        top: tab == _Section.today,
        bottom: false,
        child: content(d),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabs.contains(tab) ? tabs.indexOf(tab) : 0,
        onDestinationSelected: (i) => nav(tabs[i]),
        destinations: [
          for (final t in tabs)
            NavigationDestination(icon: Icon(t.icon), label: t.nameFor(l)),
        ],
      ),
    );
  }

  Widget more() => PopupMenuButton<String>(
    tooltip: l.twMore,
    onSelected: (v) {
      switch (v) {
        case 'reader':
          open(const ReaderScreen());
        case 'invite':
          invite();
        case 'signout':
          db.auth.signOut();
        default:
          nav(_Section.values.byName(v));
      }
    },
    itemBuilder: (_) => [
      PopupMenuItem(value: 'reader', child: Text(l.reader)),
      PopupMenuItem(value: 'invite', child: Text(l.invitePupil)),
      if (!wide)
        for (final t in [_Section.classes, _Section.calls, _Section.register])
          PopupMenuItem(value: t.name, child: Text(t.nameFor(l))),
      PopupMenuItem(value: 'signout', child: Text(l.signOut)),
    ],
  );
  Widget content(_WorkspaceData d) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final direction = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    final body = switch (tab) {
      _Section.today => todayPage(d),
      _Section.students => students(d),
      _Section.updates => updates(d),
      _Section.classes => classes(d),
      _Section.calls => calls(d),
      _Section.register => RegisterScreen(
        key: ValueKey(finishedTeacherLessons.value),
        embedded: true,
      ),
    };
    return AnimatedSwitcher(
      duration: MadrasaMotion.standard,
      switchInCurve: MadrasaMotion.standardCurve,
      switchOutCurve: MadrasaMotion.exitCurve,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: reduced
            ? child
            : SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(.018 * direction, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
      ),
      child: KeyedSubtree(key: ValueKey(tab), child: body),
    );
  }

  Widget label(String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: context.colors.ink3,
        fontSize: MadrasaType.small,
      ),
    ),
  );
  Widget muted(String value) => Text(
    value,
    style: Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: context.colors.ink2),
  );
  Widget block(List<Widget> children, {bool inset = false}) => Container(
    padding: inset ? const EdgeInsets.all(16) : null,
    decoration: BoxDecoration(
      color: wide ? null : context.colors.surface,
      border: wide
          ? Border(bottom: BorderSide(color: context.colors.line))
          : Border.all(color: context.colors.line),
      borderRadius: wide ? null : BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
  Widget todayPage(_WorkspaceData d) {
    final live = d.sessions.where((s) => s.endedAt == null).firstOrNull;
    final next =
        pupil(live?.studentId) ??
        pupil(d.tasks.firstOrNull?.studentId) ??
        widget.pupils.firstOrNull;
    final last = d.sessions
        .where((s) => s.studentId == next?.id && s.endedAt != null)
        .firstOrNull;
    final flag = d.flags.where((row) => row['id'] == next?.id).firstOrNull;
    final repeated = flag?['example_word'] as String?;
    final today = DateTime.now();
    final currentCalls = d.sessions.where(
      (s) =>
          s.mode == LessonMode.online &&
          DateUtils.isSameDay(s.startedAt.toLocal(), today),
    );
    final booked = next == null ? null : d.nextLessons[next.id];
    final appointmentsToday = [
      for (final e in d.nextLessons.entries)
        if (DateUtils.isSameDay(e.value.toLocal(), today)) e,
    ]..sort((a, b) => a.value.compareTo(b.value));
    final upcoming = d.nextLessons.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final others = <String, StudentTask>{};
    for (final task in d.tasks) {
      final deadline = task.dueDate;
      if (task.studentId != next?.id &&
          deadline != null &&
          !DateUtils.dateOnly(deadline).isAfter(DateUtils.dateOnly(today))) {
        others.putIfAbsent(task.studentId, () => task);
      }
    }
    final callsToday =
        wide && (currentCalls.isNotEmpty || appointmentsToday.isNotEmpty);
    String lastSummary(LessonSession row) {
      final from = row.fromWord, to = row.toWord;
      return [
        if (from != null && to != null) passage(from, to),
        localDay(context, row.startedAt),
      ].join(' · ');
    }

    final main = <Widget>[
      if (!wide) ...[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localDay(context, today),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.twToday,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            more(),
          ],
        ),
        const SizedBox(height: 24),
      ] else
        label(live == null ? l.twUpNext : l.lessonActive),
      if (next == null)
        muted(l.empty)
      else if (!wide)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.colors.surface,
            border: Border.all(color: context.colors.line),
            borderRadius: BorderRadius.circular(MadrasaRadius.sheet),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heroIdentity(next, taskFor(d, next)),
              if (booked != null && live == null) ...[
                const SizedBox(height: 16),
                muted(
                  '${l.homeNextLesson} · ${lessonTimeLabel(context, booked)}',
                ),
              ],
              if (last != null) ...[
                const SizedBox(height: 16),
                muted('${l.twLast} · ${lastSummary(last)}'),
              ],
              const SizedBox(height: 16),
              if (live != null)
                returnButton(next)
              else
                Row(
                  children: [
                    Expanded(flex: 3, child: callButton(next)),
                    const SizedBox(width: 8),
                    Expanded(flex: 2, child: personButton(next)),
                  ],
                ),
            ],
          ),
        )
      else ...[
        LayoutBuilder(
          builder: (context, space) {
            final identity = heroIdentity(next, trackName(next.track));
            final actions = live != null
                ? returnButton(next)
                : Wrap(
                    spacing: 8,
                    children: [personButton(next), callButton(next)],
                  );
            return space.maxWidth < 440
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [identity, const SizedBox(height: 8), actions],
                  )
                : Row(
                    children: [
                      Expanded(child: identity),
                      actions,
                    ],
                  );
          },
        ),
        const SizedBox(height: 8),
        const Divider(),
        property(l.twTask, Text(taskFor(d, next))),
        if (booked != null && live == null)
          property(l.homeNextLesson, Text(lessonTimeLabel(context, booked))),
        if (last != null) property(l.twLast, Text(lastSummary(last))),
        if (repeated != null)
          property(
            l.twComingBack,
            InkWell(
              onTap: () => select(next),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  RecordWord(wordId: repeated, layout: next.mushafLayout),
                  Text(verseReference(l, repeated)),
                  Text(
                    l.wordInLessons(flag!['example_count'] as int),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
      ],
      label(callsToday ? l.twTodayCalls : l.twLater),
      if (callsToday) ...[
        for (final session in currentCalls)
          if (pupil(session.studentId) case final s?)
            queueRow(
              s,
              localTime(context, session.startedAt),
              taskFor(d, s),
              status: session.endedAt == null
                  ? l.lessonActive
                  : attendanceLabel(l, session.attendance),
              live: live,
            ),
        for (final e in appointmentsToday)
          if (pupil(e.key) case final s?)
            queueRow(s, localTime(context, e.value), taskFor(d, s), live: live),
      ] else if (upcoming.isNotEmpty || others.isNotEmpty)
        block([
          for (final e in upcoming)
            if (pupil(e.key) case final s?)
              queueRow(
                s,
                null,
                [lessonTimeLabel(context, e.value), taskFor(d, s)].join(' · '),
                live: live,
              ),
          for (final t in others.values)
            if (!d.nextLessons.containsKey(t.studentId))
              if (pupil(t.studentId) case final s?)
                queueRow(
                  s,
                  null,
                  [
                    taskLabel(t),
                    if (t.dueDate != null)
                      l.dueBy(localDay(context, t.dueDate!)),
                  ].join(' · '),
                  live: live,
                ),
        ])
      else
        block([muted(l.twUnscheduled)], inset: true),
    ];
    final needs = <Widget>[
      label(l.twNeeds),
      if (d.flags.isEmpty)
        muted(l.noHelpFlags)
      else
        block([
          for (final f in d.flags)
            if (pupil(f['id'] as String) case final s?)
              studentRow(
                s,
                [
                  if (f['example_word'] != null) ...[
                    verseReference(l, f['example_word'] as String),
                    l.wordInLessons(f['example_count'] as int),
                  ],
                  if (f['missed_lesson'] == true) l.missedLesson,
                  if (f['repeat_tasks'] == true) l.repeatTasks,
                ].join(' · '),
              ),
        ]),
      if (wide) ...[
        label(l.twToDo),
        if (count(_Section.updates, d) > 0)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.twDrafts),
            trailing: Text('${count(_Section.updates, d)}'),
            onTap: () => nav(_Section.updates),
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.register),
          trailing: const Icon(LucideIcons.chevronRightDir),
          onTap: () => nav(_Section.register),
        ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.twTasks),
          trailing: Text('${d.tasks.length}'),
          onTap: () => nav(_Section.students),
        ),
      ],
    ];
    return ListView(
      padding: EdgeInsets.fromLTRB(24, wide ? 8 : 24, 24, 32),
      children: [
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: main,
                ),
              ),
              const SizedBox(width: 32),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: needs,
                ),
              ),
            ],
          )
        else ...[
          ...main,
          ...needs,
        ],
      ],
    );
  }

  Widget heroIdentity(Student pupil, String subtitle) => InkWell(
    onTap: () => select(pupil),
    child: Row(
      children: [
        PupilAvatar(student: pupil, size: wide ? 40 : 52),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pupil.fullName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    ),
  );

  /// Calling opens the running lesson again; there is only one at a time.
  Widget returnButton(Student s) => FilledButton.icon(
    onPressed: () => startTeacherLesson(context, s, online: true),
    icon: const Icon(LucideIcons.bookOpen, size: 18),
    label: Text(l.lessonReturn),
  );
  Widget callButton(Student s) => FilledButton.icon(
    onPressed: () => startTeacherLesson(context, s, online: true),
    icon: const Icon(LucideIcons.phone, size: 18),
    label: Text(l.lessonCall),
  );
  Widget personButton(Student s) => FilledButton.tonal(
    style: FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      backgroundColor: context.colors.surface2,
      foregroundColor: context.colors.ink,
    ),
    onPressed: () => startTeacherLesson(context, s, online: false),
    child: Text(l.lessonInPerson),
  );
  Widget property(String name, Widget value) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 100,
              child: Text(name, style: Theme.of(context).textTheme.bodySmall),
            ),
            Expanded(child: value),
          ],
        ),
      ),
      const Divider(),
    ],
  );

  /// While a lesson runs, only that pupil's row can open it again; other
  /// rows cannot start a second call.
  Widget queueRow(
    Student s,
    String? time,
    String subtitle, {
    String? status,
    LessonSession? live,
  }) => Column(
    children: [
      ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: wide ? 0 : 12),
        leading: time == null
            ? PupilAvatar(student: s, size: 32)
            : Text(
                time,
                style: const TextStyle(fontFeatures: MadrasaType.figures),
              ),
        title: Text(s.fullName),
        subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status != null) ...[
              Text(status, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(width: MadrasaSpace.sm),
            ],
            IconButton.filledTonal(
              tooltip: live?.studentId == s.id ? l.lessonReturn : l.lessonCall,
              style: IconButton.styleFrom(
                backgroundColor: context.colors.surface2,
                foregroundColor: context.colors.ink,
              ),
              icon: Icon(
                live?.studentId == s.id
                    ? LucideIcons.bookOpen
                    : LucideIcons.phone,
                size: 18,
              ),
              onPressed: live == null || live.studentId == s.id
                  ? () => startTeacherLesson(context, s, online: true)
                  : null,
            ),
          ],
        ),
        onTap: () => select(s),
      ),
      const Divider(),
    ],
  );
  Widget studentRow(Student s, String subtitle, {bool selected = false}) =>
      ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: PupilAvatar(student: s, size: 36),
        title: Text(s.fullName),
        subtitle: Text(subtitle),
        selected: selected,
        selectedTileColor: context.colors.accentSoft,
        trailing: const Icon(LucideIcons.chevronRightDir, size: 20),
        onTap: () => select(s),
      );
  Widget updates(_WorkspaceData d) {
    final msgs = d.updates.where(
      (m) => sent
          ? m.message.status == MessageStatus.sent
          : m.message.status == MessageStatus.draft,
    );
    final selected =
        msgs.where((m) => m.message.id == chosenUpdate).firstOrNull ??
        msgs.firstOrNull;
    final list = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, label: Text(l.twDrafts)),
              ButtonSegment(value: true, label: Text(l.twSent)),
            ],
            selected: {sent},
            onSelectionChanged: (v) => showSent(v.first),
          ),
        ),
        const SizedBox(height: 16),
        if (msgs.isEmpty) muted(sent ? l.familyNoSent : l.familyNoDrafts),
        for (final m in msgs)
          if (pupil(m.message.studentId) case final s?) ...[
            ListTile(
              key: ValueKey(m.message.id),
              leading: PupilAvatar(student: s, size: 36),
              title: Text(s.fullName),
              subtitle: Text(localDay(context, m.message.createdAt)),
              trailing: const Icon(LucideIcons.chevronRightDir),
              selected: wide && selected?.message.id == m.message.id,
              onTap: () => wide
                  ? selectUpdate(m.message.id)
                  : sent
                  ? open(
                      Scaffold(
                        appBar: AppBar(title: Text(s.fullName)),
                        body: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [SentUpdate(message: m.message)],
                        ),
                      ),
                    )
                  : review(m),
            ),
            const Divider(),
          ],
      ],
    );
    if (!wide || selected == null) return list;
    final s = pupil(selected.message.studentId);
    if (s == null) return list;
    return Row(
      children: [
        SizedBox(width: 244, child: list),
        const VerticalDivider(width: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                s.fullName,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              if (sent)
                SentUpdate(
                  key: ValueKey((selected.message.id, sent)),
                  message: selected.message,
                )
              else
                _DraftPreview(
                  key: ValueKey((selected.message.id, sent)),
                  student: s,
                  item: selected,
                  onReview: () => review(selected),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DraftPreview extends StatefulWidget {
  const _DraftPreview({
    super.key,
    required this.student,
    required this.item,
    required this.onReview,
  });
  final Student student;
  final FamilyMessage item;
  final VoidCallback onReview;
  @override
  State<_DraftPreview> createState() => _DraftState();
}

class _DraftState extends State<_DraftPreview> {
  late final facts = FamilyUpdateStore(
    Supabase.instance.client,
  ).facts(widget.student, widget.item.message.sessionId);
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<UpdateFacts>(
          future: facts,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text(l.unavailable);
            if (!snapshot.hasData) return const LinearProgressIndicator();
            return Text(snapshot.requireData.render('en').body);
          },
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: widget.onReview,
          child: Text(l.familyReviewTitle),
        ),
      ],
    );
  }
}
