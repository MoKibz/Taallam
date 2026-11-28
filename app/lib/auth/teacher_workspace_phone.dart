part of 'teacher_workspace.dart';

extension _TeacherPhone on _TeacherState {
  static const tabs = [_Section.today, _Section.students, _Section.updates];

  /// Room under scrolling content for the floating capsule (and the add button).
  double bottomSpace({bool fab = false}) =>
      MediaQuery.paddingOf(context).bottom +
      MadrasaSpace.xl +
      (fab ? 56 + MadrasaSpace.lg : 0);

  Widget phone(_WorkspaceData d) {
    final selected = tabs.contains(tab) ? tabs.indexOf(tab) : tabs.length;
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: tab.nameFor(l),
              caption: tab == _Section.today
                  ? localDay(context, DateTime.now())
                  : null,
              avatar: TeacherAvatar(
                name: widget.profile.fullName,
                photoUrl: photo,
                picture: teacherPicture,
                size: 40,
              ),
              avatarTooltip: l.homeOptions,
              onAvatar: () => showMore(d),
              actions: [
                if (tab == _Section.students)
                  HeaderAction(
                    icon: LucideIcons.userPlus,
                    tooltip: l.invitePupil,
                    onPressed: invite,
                  ),
                HeaderAction(
                  icon: LucideIcons.settings2,
                  tooltip: TeacherToolsStrings.of(context).settings,
                  onPressed: () => showMore(d),
                ),
              ],
            ),
            Expanded(child: content(d)),
          ],
        ),
      ),
      bottomNavigationBar: FloatingNavBar(
        selectedIndex: selected,
        onSelected: (i) => i < tabs.length ? nav(tabs[i]) : showMore(d),
        items: [
          for (final t in tabs)
            NavItem(
              icon: t.icon,
              label: t.nameFor(l),
              count: t == _Section.updates ? count(t, d) : 0,
            ),
          NavItem(icon: LucideIcons.layoutGrid, label: l.twMore),
        ],
      ),
    );
  }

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
        revision: registerRevision,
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
  Widget small(String value) => Text(
    value,
    style: Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: context.colors.ink2),
  );
  Widget muted(String value) => Text(
    value,
    style: Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: context.colors.ink2),
  );

  /// A grouped surface; rows inside are separated by hairlines.
  Widget block(List<Widget> children, {bool inset = false}) => Container(
    padding: inset ? const EdgeInsets.all(MadrasaSpace.lg) : null,
    decoration: BoxDecoration(
      color: wide ? null : context.colors.surface,
      border: wide
          ? Border(bottom: BorderSide(color: context.colors.line))
          : Border.all(color: context.colors.line),
      borderRadius: wide ? null : BorderRadius.circular(MadrasaRadius.card),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: inset
          ? children
          : [
              for (final (i, child) in children.indexed) ...[
                if (i > 0)
                  Divider(
                    indent: wide ? 0 : MadrasaSpace.md,
                    endIndent: wide ? 0 : MadrasaSpace.md,
                  ),
                child,
              ],
            ],
    ),
  );
  Widget todayPage(_WorkspaceData d) {
    final live = d.sessions.where((s) => s.endedAt == null).firstOrNull;
    final next =
        pupil(live?.studentId) ??
        pupil(
          (d.nextLessons.entries.toList()
                ..sort((a, b) => a.value.compareTo(b.value)))
              .firstOrNull
              ?.key,
        ) ??
        pupil(d.tasks.firstOrNull?.studentId) ??
        widget.pupils.firstOrNull;
    final last = d.sessions
        .where((s) => s.studentId == next?.id && s.endedAt != null)
        .firstOrNull;
    final flag = d.flags.where((row) => row['id'] == next?.id).firstOrNull;
    final repeated = flag?['example_word'] as String?;
    final today = DateTime.now();
    final latestCalls = <String, LessonSession>{};
    for (final session in d.sessions) {
      if (session.studentId != next?.id &&
          session.mode == LessonMode.online &&
          DateUtils.isSameDay(session.startedAt.toLocal(), today)) {
        latestCalls.putIfAbsent(session.studentId, () => session);
      }
    }
    final currentCalls = latestCalls.values;
    final booked = next == null ? null : d.nextLessons[next.id];
    final appointmentsToday = [
      for (final e in d.nextLessons.entries)
        if (e.key != next?.id &&
            !latestCalls.containsKey(e.key) &&
            DateUtils.isSameDay(e.value.toLocal(), today))
          e,
    ]..sort((a, b) => a.value.compareTo(b.value));
    // The hero card already carries the first pupil's next lesson.
    final upcoming =
        d.nextLessons.entries.where((e) => e.key != next?.id).toList()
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

    final drafts = count(_Section.updates, d);
    final main = <Widget>[
      if (!wide) ...[
        ActionTiles(
          tiles: [
            ActionTile(
              primary: true,
              icon: live == null ? LucideIcons.phone : LucideIcons.bookOpen,
              label: live == null ? l.lessonCall : l.lessonReturn,
              onPressed: next == null
                  ? null
                  : () => startTeacherLesson(context, next, online: true),
            ),
            ActionTile(
              icon: LucideIcons.mosque,
              label: l.lessonInPerson,
              onPressed: next == null || live != null
                  ? null
                  : () => startTeacherLesson(context, next, online: false),
            ),
            ActionTile(
              icon: _Section.register.icon,
              label: l.register,
              onPressed: () => nav(_Section.register),
            ),
          ],
        ),
      ],
      label(live == null ? l.twUpNext : l.lessonActive),
      if (next == null)
        EmptyState(
          icon: LucideIcons.usersRound,
          title: l.empty,
          message: l.shellInviteHint,
        )
      else if (!wide)
        block(inset: true, [
          heroIdentity(next, taskFor(d, next)),
          if (booked != null && live == null) ...[
            const SizedBox(height: MadrasaSpace.md),
            small('${l.homeNextLesson} · ${lessonTimeLabel(context, booked)}'),
          ],
          if (last != null) ...[
            const SizedBox(height: MadrasaSpace.xs),
            small('${l.twLast} · ${lastSummary(last)}'),
          ],
        ])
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
        EmptyState(
          icon: LucideIcons.calendarClock,
          title: l.twUnscheduled,
          message: l.shellNoLessonHint,
        ),
    ];
    final needs = <Widget>[
      label(l.twNeeds),
      if (d.flags.isEmpty)
        muted(l.noHelpFlags)
      else
        block([
          for (final f in d.flags.take(3))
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
        block([
          if (drafts > 0)
            ShellRow(
              leading: Icon(_Section.updates.icon, color: context.colors.ink2),
              title: l.twDrafts,
              trailing: Text('$drafts'),
              onTap: () => nav(_Section.updates),
            ),
          ShellRow(
            leading: Icon(LucideIcons.listChecks, color: context.colors.ink2),
            title: l.twTasks,
            trailing: Text('${d.tasks.length}'),
            onTap: () => nav(_Section.students),
          ),
        ]),
      ],
    ];
    return ListView(
      padding: EdgeInsets.fromLTRB(
        wide ? MadrasaSpace.xl : MadrasaSpace.lg,
        MadrasaSpace.sm,
        wide ? MadrasaSpace.xl : MadrasaSpace.lg,
        bottomSpace(),
      ),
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
    borderRadius: BorderRadius.circular(MadrasaRadius.card),
    onTap: () => select(pupil),
    child: Row(
      children: [
        PupilAvatar(student: pupil, size: wide ? 40 : 48),
        const SizedBox(width: MadrasaSpace.md),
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

  /// A round call button for a row; it reopens the lesson that is running.
  Widget rowCall(Student s, LessonSession? live) => IconButton.filledTonal(
    tooltip: live?.studentId == s.id ? l.lessonReturn : l.lessonCall,
    style: IconButton.styleFrom(
      backgroundColor: context.colors.surface2,
      foregroundColor: context.colors.ink,
    ),
    icon: Icon(
      live?.studentId == s.id ? LucideIcons.bookOpen : LucideIcons.phone,
      size: 18,
    ),
    onPressed: live == null || live.studentId == s.id
        ? () => startTeacherLesson(context, s, online: true)
        : null,
  );

  /// While a lesson runs, only that pupil's row can open it again; other
  /// rows cannot start a second call.
  Widget queueRow(
    Student s,
    String? time,
    String subtitle, {
    String? status,
    LessonSession? live,
  }) => ShellRow(
    leading: time == null
        ? PupilAvatar(student: s, size: 36)
        : SizedBox(
            width: 52,
            child: Text(
              time,
              maxLines: 1,
              softWrap: false,
              style: const TextStyle(fontFeatures: MadrasaType.figures),
            ),
          ),
    title: s.fullName,
    subtitle: subtitle,
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (status != null) ...[
          Text(status, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(width: MadrasaSpace.sm),
        ],
        rowCall(s, live),
      ],
    ),
    onTap: () => select(s),
  );
  Widget studentRow(Student s, String subtitle, {bool selected = false}) =>
      ShellRow(
        leading: PupilAvatar(student: s, size: 40),
        title: s.fullName,
        subtitle: subtitle,
        selected: selected,
        onTap: () => select(s),
      );

  Widget updates(_WorkspaceData d) {
    final threads = pupilUpdateThreads(
      d.updates,
      sent ? MessageStatus.sent : MessageStatus.draft,
    );
    final selectedId = threads.containsKey(chosenUpdate)
        ? chosenUpdate
        : wide
        ? threads.keys.firstOrNull
        : null;
    final selected = pupil(selectedId);
    final rows = [
      for (final thread in threads.entries)
        if (pupil(thread.key) case final s?)
          ShellRow(
            key: ValueKey(s.id),
            leading: PupilAvatar(student: s, size: 40),
            title: s.fullName,
            subtitle: localDay(context, thread.value.first.message.createdAt),
            trailing: Text(
              '${thread.value.length}',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            selected: wide && selected == s,
            onTap: () => selectUpdate(s.id),
          ),
    ];
    final side = wide ? MadrasaSpace.sm : MadrasaSpace.lg;
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide) const SizedBox(height: MadrasaSpace.sm),
        updateChips(d, padding: EdgeInsets.symmetric(horizontal: side)),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              side,
              MadrasaSpace.sm,
              side,
              bottomSpace(),
            ),
            children: [
              if (rows.isEmpty)
                sent
                    ? EmptyState(
                        icon: LucideIcons.mailOpen,
                        title: l.shellNothingSent,
                        message: l.shellSentHint,
                      )
                    : EmptyState(
                        icon: LucideIcons.mailCheck,
                        title: l.shellAllSent,
                        message: l.familyNoDrafts,
                      )
              else if (wide)
                ...rows
              else
                block(rows),
            ],
          ),
        ),
      ],
    );
    if (selected == null) return list;
    final items = threads[selected.id]!;
    final detail = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: side,
            vertical: MadrasaSpace.sm,
          ),
          child: Row(
            children: [
              if (!wide)
                IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(LucideIcons.arrowLeftDir),
                  onPressed: () => selectUpdate(null),
                ),
              PupilAvatar(student: selected, size: 36),
              const SizedBox(width: MadrasaSpace.md),
              Expanded(
                child: Text(
                  selected.fullName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: ListView.separated(
            key: PageStorageKey((selected.id, sent)),
            padding: EdgeInsets.fromLTRB(
              MadrasaSpace.lg,
              MadrasaSpace.md,
              MadrasaSpace.lg,
              bottomSpace(),
            ),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Padding(
              padding: EdgeInsets.symmetric(vertical: MadrasaSpace.md),
              child: Divider(),
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              return Column(
                key: ValueKey(item.message.id),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  small(
                    '${localDay(context, item.message.createdAt)} · ${localTime(context, item.message.createdAt)}',
                  ),
                  const SizedBox(height: MadrasaSpace.sm),
                  if (sent)
                    SentUpdate(message: item.message)
                  else
                    _DraftPreview(
                      student: selected,
                      item: item,
                      onReview: () => review(item),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
    if (!wide) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) selectUpdate(null);
        },
        child: detail,
      );
    }
    return Row(
      children: [
        SizedBox(width: 280, child: list),
        const VerticalDivider(width: 1),
        Expanded(child: detail),
      ],
    );
  }
}

class _DraftPreview extends StatefulWidget {
  const _DraftPreview({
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
