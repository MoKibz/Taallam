import 'package:flutter/material.dart';
import '../l10n/teacher_action_strings.dart';
import '../l10n/wrap_strings.dart';
import 'homework_passage_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../profile/profile_labels.dart';
import '../quran/quran_data.dart';
import '../quran/references.dart';

String taskLabel(AppLocalizations l, TaskKind kind) => switch (kind) {
  TaskKind.reading => l.reading,
  TaskKind.sabak => l.sabak,
  TaskKind.sabqi => l.sabqi,
  TaskKind.manzil => l.manzil,
};

class WrapUpSheet extends StatefulWidget {
  const WrapUpSheet({
    super.key,
    required this.tasks,
    required this.onSubmit,
    required this.first,
    required this.last,
    required this.hifz,
    this.layout = MushafLayout.madani15,
    this.page = 1,
  });
  final List<StudentTask> tasks;
  final String? first, last;
  final bool hifz;
  final MushafLayout layout;
  final int page;
  final Future<void> Function(Map<String, dynamic>) onSubmit;
  @override
  State<WrapUpSheet> createState() => _WrapState();
}

class _NextTask {
  _NextTask(this.kind, this.first, this.last);
  final TaskKind kind;
  String first, last;
  DateTime due = DateTime.now().add(const Duration(days: 1));
  Map<String, String> toJson() => {
    'kind': kind.name,
    'from_word': first.trim(),
    'to_word': last.trim(),
    'due_date': due.toIso8601String().split('T').first,
  };
}

class _WrapState extends State<WrapUpSheet> {
  final grades = <String, String>{};
  late final primary = widget.hifz ? TaskKind.sabak : TaskKind.reading;
  late final next = <TaskKind, _NextTask>{
    primary: _NextTask(primary, widget.first ?? '', widget.last ?? ''),
    if (widget.hifz)
      for (final k in [TaskKind.sabqi, TaskKind.manzil])
        k: _NextTask(k, '', ''),
  };
  late final selected = <TaskKind>{
    if (widget.first != null && widget.last != null) primary,
  };
  String note = '', instruction = '';
  String? error;

  void grade(String id, String status, bool chosen) => setState(() {
    if (chosen) {
      grades[id] = status;
    } else {
      grades.remove(id);
    }
  });

  bool submitting = false;

  Future<void> finish() async {
    if (submitting) return;
    final l = AppLocalizations.of(context)!;
    final planned = [
      for (final task in next.values)
        if (selected.contains(task.kind)) task.toJson(),
    ];
    if (planned.any(
      (task) =>
          QuranData.wordsInRange(task['from_word']!, task['to_word']!).isEmpty,
    )) {
      setState(() => error = l.lessonInvalidWords);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      submitting = true;
      error = null;
    });
    try {
      await widget.onSubmit(<String, dynamic>{
        'grades': [
          for (final grade in grades.entries)
            {'task_id': grade.key, 'status': grade.value},
        ],
        'next_tasks': planned,
        'homework_instruction': instruction.trim().isEmpty
            ? null
            : instruction.trim(),
        'note': note.trim().isEmpty ? null : note.trim(),
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          submitting = false;
          error = TeacherActionStrings.of(context).endFailed;
        });
      }
      return;
    }
    // A remote end may already have closed the sheet and its lesson.
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.pop(context, true);
    }
  }

  Widget taskFields(_NextTask task, AppLocalizations l) => Column(
    key: ValueKey(task.kind),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (widget.hifz)
        Text(
          taskLabel(l, task.kind),
          style: Theme.of(context).textTheme.titleSmall,
        ),
      OutlinedButton.icon(
        key: ValueKey('pick-${task.kind.name}'),
        icon: const Icon(LucideIcons.bookOpen),
        label: Text(
          task.first.isEmpty
              ? WrapStrings.of(context).choose
              : rangeReference(l, task.first, task.last),
        ),
        onPressed: () async {
          final range = await showDialog<(String, String)>(
            context: context,
            builder: (_) => HomeworkPassagePicker(
              layout: widget.layout,
              page: widget.page,
              first: task.first.isEmpty ? null : task.first,
              last: task.last.isEmpty ? null : task.last,
            ),
          );
          if (mounted && range != null) {
            setState(() {
              task.first = range.$1;
              task.last = range.$2;
            });
          }
        },
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l.lessonDue),
        subtitle: Text(localDay(context, task.due)),
        trailing: IconButton(
          tooltip: l.lessonDate,
          icon: const Icon(LucideIcons.calendar),
          onPressed: () async {
            final today = DateUtils.dateOnly(DateTime.now());
            final chosen = await showDatePicker(
              context: context,
              initialDate: task.due,
              firstDate: today,
              lastDate: DateTime(today.year + 3),
            );
            if (mounted && chosen != null) setState(() => task.due = chosen);
          },
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return PopScope<bool>(
      canPop: !submitting,
      child: AbsorbPointer(
        absorbing: submitting,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  TeacherActionStrings.of(context).summary,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (widget.tasks.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(l.lessonHeardTasks),
                  ),
                for (final task in widget.tasks) ...[
                  Text(
                    '${taskLabel(l, task.kind)} · ${rangeReference(l, task.fromWord, task.toWord)}',
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(l.done),
                        selected: grades[task.id] == 'done',
                        onSelected: (v) => grade(task.id, 'done', v),
                      ),
                      ChoiceChip(
                        label: Text(l.needsRepeat),
                        selected: grades[task.id] == 'needs_repeat',
                        onSelected: (v) => grade(task.id, 'needs_repeat', v),
                      ),
                    ],
                  ),
                ],
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(widget.hifz ? l.lessonNextTasks : l.lessonNext),
                  value: selected.contains(primary),
                  onChanged: (enabled) => setState(() {
                    if (enabled) {
                      selected.add(primary);
                    } else {
                      selected.clear();
                    }
                  }),
                ),
                if (selected.contains(primary)) taskFields(next[primary]!, l),
                if (widget.hifz && selected.contains(primary)) ...[
                  Text(l.lessonExtraRevision),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final k in [TaskKind.sabqi, TaskKind.manzil])
                        FilterChip(
                          label: Text(taskLabel(l, k)),
                          selected: selected.contains(k),
                          onSelected: (v) => setState(() {
                            if (v) {
                              selected.add(k);
                            } else {
                              selected.remove(k);
                            }
                          }),
                        ),
                    ],
                  ),
                  for (final k in [TaskKind.sabqi, TaskKind.manzil])
                    if (selected.contains(k)) taskFields(next[k]!, l),
                ],
                TextField(
                  key: const ValueKey('wrap-homework'),
                  decoration: InputDecoration(
                    labelText: WrapStrings.of(context).instruction,
                  ),
                  maxLength: 2000,
                  maxLines: 2,
                  onChanged: (v) => instruction = v,
                ),
                TextField(
                  key: const ValueKey('wrap-private-note'),
                  maxLength: 2000,
                  decoration: InputDecoration(
                    labelText: WrapStrings.of(context).privateNote,
                  ),
                  maxLines: 2,
                  onChanged: (v) => note = v,
                ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: submitting
                          ? null
                          : () => Navigator.pop(context),
                      child: Text(
                        MaterialLocalizations.of(context).cancelButtonLabel,
                      ),
                    ),
                    FilledButton.icon(
                      key: const ValueKey('wrap-end-for-everyone'),
                      onPressed: submitting ? null : finish,
                      icon: const Icon(LucideIcons.check),
                      label: Text(
                        submitting
                            ? TeacherActionStrings.of(context).endingLesson
                            : TeacherActionStrings.of(context).endLesson,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
