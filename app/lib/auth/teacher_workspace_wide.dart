part of 'teacher_workspace.dart';

extension _TeacherWide on _TeacherState {
  Widget desktop(_WorkspaceData d) => Scaffold(
    body: SafeArea(
      child: Row(
        children: [
          Container(
            width: 208,
            color: context.colors.surface2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 72,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: MadrasaSpace.lg,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        d.org ?? l.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: MadrasaSpace.sm,
                    ),
                    children: [
                      for (final t in _Section.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: RailItem(
                            icon: t.icon,
                            label: t.nameFor(l),
                            count: count(t, d),
                            selected: t == tab,
                            onTap: () => nav(t),
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(),
                AnimatedSize(
                  alignment: Alignment.bottomCenter,
                  duration: shellMotion(context),
                  child: toolsExpanded
                      ? ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: MediaQuery.sizeOf(context).height * .34,
                          ),
                          child: ListView(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            children: [
                              for (final tool in classroomTools(d))
                                RailItem(
                                  icon: tool.icon,
                                  label: tool.label,
                                  selected: false,
                                  onTap: () => openTool(tool.value),
                                ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                Semantics(
                  expanded: toolsExpanded,
                  child: RailItem(
                    icon: LucideIcons.layoutGrid,
                    label: TeacherToolsStrings.of(context).moreTools,
                    selected: toolsExpanded,
                    onTap: toggleTools,
                  ),
                ),
                InkWell(
                  onTap: () => showMore(d),
                  child: Padding(
                    padding: const EdgeInsets.all(MadrasaSpace.md),
                    child: Row(
                      children: [
                        TeacherAvatar(
                          name: widget.profile.fullName,
                          photoUrl: photo,
                          picture: teacherPicture,
                          size: 32,
                        ),
                        const SizedBox(width: MadrasaSpace.md),
                        Expanded(
                          child: Text(
                            widget.profile.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          VerticalDivider(width: 1, color: context.colors.line),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScreenHeader(
                  title: tab.nameFor(l),
                  caption: tab == _Section.today
                      ? localDay(context, DateTime.now())
                      : null,
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    MadrasaSpace.xl,
                    MadrasaSpace.sm,
                    MadrasaSpace.lg,
                    MadrasaSpace.sm,
                  ),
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
                const Divider(),
                Expanded(child: content(d)),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget students(_WorkspaceData d) {
    final visible = visiblePupils(d);
    final selected =
        visible.where((s) => s.id == chosen).firstOrNull ?? visible.firstOrNull;
    final side = wide ? MadrasaSpace.sm : MadrasaSpace.lg;
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(side, MadrasaSpace.sm, side, 0),
          child: TextFormField(
            key: const ValueKey('teacher-student-search'),
            initialValue: search,
            onChanged: filter,
            decoration: InputDecoration(
              suffixIcon: PopupMenuButton<StudentSort>(
                icon: const Icon(LucideIcons.listFilter, size: 19),
                tooltip: TeacherToolsStrings.of(context).sort,
                initialValue: studentSort,
                onSelected: sortPupils,
                itemBuilder: (context) {
                  final text = TeacherToolsStrings.of(context);
                  return [
                    for (final entry in [
                      (StudentSort.name, text.byName),
                      (StudentSort.nextLesson, text.nextLesson),
                      (StudentSort.recentLesson, text.recent),
                    ])
                      CheckedPopupMenuItem(
                        value: entry.$1,
                        checked: studentSort == entry.$1,
                        child: Text(entry.$2),
                      ),
                  ];
                },
              ),
              prefixIcon: const Icon(LucideIcons.search, size: 20),
              hintText: l.twSearch,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: MadrasaSpace.lg,
                vertical: MadrasaSpace.md,
              ),
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(999)),
                borderSide: BorderSide.none,
              ),
              enabledBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(999)),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: const BorderRadius.all(Radius.circular(999)),
                borderSide: BorderSide(color: context.colors.accent, width: 2),
              ),
              fillColor: context.colors.surface2,
            ),
          ),
        ),
        const SizedBox(height: MadrasaSpace.xs),
        studentChips(padding: EdgeInsets.symmetric(horizontal: side)),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              side,
              MadrasaSpace.sm,
              side,
              wide
                  ? MadrasaSpace.xl
                  : MediaQuery.paddingOf(context).bottom +
                        MadrasaSpace.xl +
                        56 +
                        MadrasaSpace.lg,
            ),
            children: [
              if (visible.isEmpty)
                EmptyState(
                  icon: LucideIcons.searchX,
                  title: l.twNoMatch,
                  message: l.shellNoMatchHint,
                )
              else if (wide)
                for (final s in visible)
                  studentRow(s, taskFor(d, s), selected: s.id == selected?.id)
              else
                block([for (final s in visible) studentRow(s, taskFor(d, s))]),
            ],
          ),
        ),
      ],
    );
    if (!wide) return list;
    return Row(
      children: [
        SizedBox(width: 280, child: list),
        const VerticalDivider(width: 1),
        Expanded(
          child: selected == null
              ? const SizedBox()
              : record(selected, embedded: true),
        ),
      ],
    );
  }

  EdgeInsets get sectionPadding => EdgeInsets.fromLTRB(
    wide ? MadrasaSpace.xl : MadrasaSpace.lg,
    0,
    wide ? MadrasaSpace.xl : MadrasaSpace.lg,
    MediaQuery.paddingOf(context).bottom + MadrasaSpace.xl,
  );

  Widget classes(_WorkspaceData d) {
    final tracks = StudentTrack.values.where(
      (t) => widget.pupils.any((s) => s.track == t),
    );
    return ListView(
      padding: sectionPadding,
      children: [
        label(l.twTrackGroups),
        if (tracks.isEmpty)
          EmptyState(
            icon: LucideIcons.graduationCap,
            title: l.empty,
            message: l.shellInviteHint,
          ),
        for (final t in tracks)
          ExpansionTile(
            key: PageStorageKey(t),
            shape: const Border(),
            collapsedShape: const Border(),
            leading: const Icon(LucideIcons.graduationCap),
            title: Text(trackName(t)),
            trailing: Text(
              '${widget.pupils.where((s) => s.track == t).length}',
            ),
            children: [
              for (final s in widget.pupils.where((s) => s.track == t))
                studentRow(s, taskFor(d, s)),
            ],
          ),
      ],
    );
  }

  Widget calls(_WorkspaceData d) {
    final byPupil = <String, List<LessonSession>>{};
    for (final session in d.sessions.where(
      (s) => s.mode == LessonMode.online,
    )) {
      (byPupil[session.studentId] ??= []).add(session);
    }
    final live = d.sessions.where((s) => s.endedAt == null).firstOrNull;
    String when(LessonSession session) =>
        '${localDay(context, session.startedAt)} · ${localTime(context, session.startedAt)}';
    String status(LessonSession session) => session.endedAt == null
        ? l.lessonActive
        : attendanceLabel(l, session.attendance);
    return ListView(
      padding: sectionPadding,
      children: [
        label(l.twPastCalls),
        if (byPupil.isEmpty)
          EmptyState(
            icon: LucideIcons.phoneOff,
            title: l.shellNoCalls,
            message: l.shellCallsHint,
          )
        else
          block([
            for (final entry in byPupil.entries)
              if (pupil(entry.key) case final student?)
                Row(
                  children: [
                    Expanded(
                      child: ExpansionTile(
                        key: PageStorageKey('calls-${student.id}'),
                        tilePadding: EdgeInsets.zero,
                        leading: PupilAvatar(student: student, size: 40),
                        title: Text(student.fullName),
                        subtitle: Text(
                          '${when(entry.value.first)} · ${status(entry.value.first)}',
                        ),
                        children: [
                          for (final call in entry.value)
                            ListTile(
                              dense: true,
                              title: Text(when(call)),
                              subtitle: Text(status(call)),
                            ),
                          ListTile(
                            leading: const Icon(LucideIcons.userRound),
                            title: Text(l.profileDetails),
                            onTap: () => select(student),
                          ),
                        ],
                      ),
                    ),
                    rowCall(student, live),
                  ],
                ),
          ]),
      ],
    );
  }
}
