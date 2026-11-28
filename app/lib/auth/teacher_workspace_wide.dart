part of 'teacher_workspace.dart';

extension _TeacherWide on _TeacherState {
  Widget desktop(_WorkspaceData d) => Scaffold(
    backgroundColor: context.colors.surface,
    body: SafeArea(
      child: Row(
        children: [
          Container(
            width: 184,
            color: context.colors.surface2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 52,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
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
                const Divider(),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    children: [
                      for (final t in _Section.values)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          child: Material(
                            color: t == tab
                                ? context.colors.accentSoft
                                : context.colors.surface2,
                            borderRadius: BorderRadius.circular(8),
                            child: ListTile(
                              dense: true,
                              minTileHeight: 48,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              leading: Icon(t.icon, size: 20),
                              horizontalTitleGap: 10,
                              title: Text(t.nameFor(l)),
                              trailing: count(t, d) > 0
                                  ? Text('${count(t, d)}')
                                  : null,
                              selected: t == tab,
                              onTap: () => nav(t),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: TeacherAvatar(
                    name: widget.profile.fullName,
                    photoUrl:
                        db.auth.currentUser?.userMetadata?['avatar_url']
                            as String?,
                    size: 32,
                  ),
                  title: Text(widget.profile.fullName),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ],
            ),
          ),
          VerticalDivider(width: 1, color: context.colors.line),
          Expanded(
            child: Column(
              children: [
                SizedBox(
                  height: 52,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 24,
                      end: 8,
                    ),
                    child: Row(
                      children: [
                        Text(
                          tab.nameFor(l),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(width: 12),
                        if (tab == _Section.today)
                          Expanded(
                            child: muted(localDay(context, DateTime.now())),
                          )
                        else
                          const Spacer(),
                        if (tab == _Section.students)
                          TextButton.icon(
                            onPressed: invite,
                            icon: const Icon(LucideIcons.userPlus),
                            label: Text(l.invitePupil),
                          ),
                        IconButton(
                          tooltip: l.refresh,
                          onPressed: reload,
                          icon: const Icon(LucideIcons.refreshCw),
                        ),
                        more(),
                      ],
                    ),
                  ),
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
    final visible = widget.pupils
        .where(
          (s) => s.fullName.toLowerCase().contains(search.trim().toLowerCase()),
        )
        .toList();
    final selected =
        visible.where((s) => s.id == chosen).firstOrNull ?? visible.firstOrNull;
    final list = Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextFormField(
            key: const ValueKey('teacher-student-search'),
            initialValue: search,
            onChanged: filter,
            decoration: InputDecoration(
              prefixIcon: const Icon(LucideIcons.search),
              labelText: l.twSearch,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: muted(l.twNoMatch),
                ),
              for (final s in visible) ...[
                studentRow(
                  s,
                  taskFor(d, s),
                  selected: wide && s.id == selected?.id,
                ),
                const Divider(),
              ],
            ],
          ),
        ),
      ],
    );
    if (!wide) return list;
    return Row(
      children: [
        SizedBox(width: 244, child: list),
        const VerticalDivider(width: 1),
        Expanded(
          child: selected == null
              ? const SizedBox()
              : record(selected, embedded: true),
        ),
      ],
    );
  }

  Widget classes(_WorkspaceData d) {
    final tracks = StudentTrack.values.where(
      (t) => widget.pupils.any((s) => s.track == t),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        label(l.twTrackGroups),
        if (tracks.isEmpty) muted(l.empty),
        for (final t in tracks)
          ExpansionTile(
            key: PageStorageKey(t),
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
    final rows = d.sessions.where((s) => s.mode == LessonMode.online);
    final live = d.sessions.where((s) => s.endedAt == null).firstOrNull;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        label(l.twPastCalls),
        if (rows.isEmpty) muted(l.noHistory),
        for (final r in rows)
          if (pupil(r.studentId) case final s?) ...[
            ListTile(
              leading: PupilAvatar(student: s, size: 36),
              title: Text(s.fullName),
              subtitle: Text(
                '${localDay(context, r.startedAt)} · ${r.endedAt == null ? l.lessonActive : attendanceLabel(l, r.attendance)}',
              ),
              trailing: IconButton(
                icon: Icon(
                  live?.studentId == s.id
                      ? LucideIcons.bookOpen
                      : LucideIcons.phone,
                ),
                tooltip: live?.studentId == s.id
                    ? l.lessonReturn
                    : l.lessonCall,
                onPressed: live == null || live.studentId == s.id
                    ? () => startTeacherLesson(context, s, online: true)
                    : null,
              ),
              onTap: () => select(s),
            ),
            const Divider(),
          ],
      ],
    );
  }
}
