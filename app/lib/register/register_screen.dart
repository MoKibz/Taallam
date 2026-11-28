import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/shell/shell.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../profile/profile_labels.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    this.editable = true,
    this.embedded = false,
    this.revision = 0,
  });
  final bool editable, embedded;
  final int revision;
  @override
  State<RegisterScreen> createState() => _RegisterState();
}

class _RegisterState extends State<RegisterScreen> {
  final client = Supabase.instance.client;
  DateTime date = DateUtils.dateOnly(DateTime.now());
  late Future<List<Map<String, dynamic>>> entries = load();
  bool saving = false;
  Future<List<Map<String, dynamic>>> load() async {
    final nextDate = DateTime(date.year, date.month, date.day + 1);
    return await client
        .from('sessions')
        .select('*, students(full_name), attendance_edits(*)')
        .gte('started_at', date.toUtc().toIso8601String())
        .lt('started_at', nextDate.toUtc().toIso8601String())
        .order('started_at');
  }

  @override
  void didUpdateWidget(RegisterScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) entries = load();
  }

  Future<void> chooseDate() async {
    final result = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (result != null && mounted) {
      setState(() {
        date = result;
        entries = load();
      });
    }
  }

  Future<void> correct(LessonSession lesson, Attendance replacement) async {
    if (saving || lesson.attendance == replacement) return;
    setState(() => saving = true);
    try {
      await client.rpc(
        'correct_attendance',
        params: {
          'p_session': lesson.id,
          'p_previous': lesson.attendance?.name,
          'p_replacement': replacement.name,
        },
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.unavailable)),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
          entries = load();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final list = ListView(
      padding: EdgeInsets.fromLTRB(
        MadrasaSpace.lg,
        MadrasaSpace.sm,
        MadrasaSpace.lg,
        MediaQuery.paddingOf(context).bottom + MadrasaSpace.xl,
      ),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: MaterialLocalizations.of(context).previousPageTooltip,
              icon: const Icon(LucideIcons.chevronLeftDir),
              onPressed: () => setState(() {
                date = DateTime(date.year, date.month, date.day - 1);
                entries = load();
              }),
            ),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(LucideIcons.calendar),
                onPressed: chooseDate,
                label: Text(localDay(context, date)),
              ),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).nextPageTooltip,
              icon: const Icon(LucideIcons.chevronRightDir),
              onPressed: () => setState(() {
                date = DateTime(date.year, date.month, date.day + 1);
                entries = load();
              }),
            ),
          ],
        ),
        FutureBuilder(
          future: entries,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return TextButton(
                onPressed: () => setState(() {
                  entries = load();
                }),
                child: Text(l.retry),
              );
            }
            if (!snapshot.hasData) return const LinearProgressIndicator();
            if (snapshot.requireData.isEmpty) {
              return EmptyState(
                icon: LucideIcons.calendarX,
                title: l.noLessonsOnDate,
                message: l.shellOtherDay,
              );
            }
            return Column(
              children: [for (final row in snapshot.requireData) entry(row, l)],
            );
          },
        ),
      ],
    );
    if (widget.embedded) {
      return Material(type: MaterialType.transparency, child: list);
    }
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(back: true, title: l.register),
            Expanded(child: list),
          ],
        ),
      ),
    );
  }

  Widget entry(Map<String, dynamic> row, AppLocalizations l) {
    final lesson = LessonSession.fromJson(row);
    final changes =
        (row['attendance_edits'] as List)
            .cast<Map<String, dynamic>>()
            .map(AttendanceEdit.fromJson)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final pupil = row['students']['full_name'] as String;
    final time = localTime(context, lesson.startedAt);
    final mode = lesson.mode == LessonMode.online ? l.onlineLesson : l.inPerson;
    final choose = Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final value in Attendance.values)
          ChoiceChip(
            label: Text(attendanceLabel(l, value)),
            selected: lesson.attendance == value,
            onSelected: saving || !widget.editable
                ? null
                : (_) => correct(lesson, value),
          ),
      ],
    );
    return Container(
      key: ValueKey(lesson.id),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, space) {
                if (space.maxWidth >= 680) {
                  return Row(
                    children: [
                      SizedBox(width: 80, child: Text(time)),
                      Expanded(
                        flex: 2,
                        child: Text(
                          pupil,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Expanded(child: Text(mode)),
                      Expanded(flex: 3, child: choose),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pupil, style: Theme.of(context).textTheme.titleMedium),
                    Text('$time · $mode'),
                    const SizedBox(height: 8),
                    choose,
                  ],
                );
              },
            ),
            if (lesson.attendance == null) Text(l.unknownAttendance),
            if (changes.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(l.correctionLog),
                children: [
                  for (final change in changes)
                    ListTile(
                      title: Text(
                        '${attendanceLabel(l, change.previous)} → ${attendanceLabel(l, change.replacement)}',
                      ),
                      subtitle: Text(localDayTime(context, change.createdAt)),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
