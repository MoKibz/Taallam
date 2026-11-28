import '../core/reading_timer.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../quran/quran_page.dart';
import '../quran/reader_screen.dart';
import '../quran/reading_preference.dart';
import '../quran/references.dart';

class HifzLessonParts extends StatefulWidget {
  final String studentId;
  final Future<void> Function(StudentTask) onSelect;
  const HifzLessonParts({
    super.key,
    required this.studentId,
    required this.onSelect,
  });
  @override
  State<HifzLessonParts> createState() => _PartsState();
}

class _PartsState extends State<HifzLessonParts> {
  TaskKind kind = TaskKind.sabak;
  late final tasks = QuranData.load().then(
    (_) => Supabase.instance.client
        .from('tasks')
        .select()
        .eq('student_id', widget.studentId)
        .neq('kind', 'reading')
        .order('created_at', ascending: false),
  );
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    String label(TaskKind k) => switch (k) {
      TaskKind.sabak => l.sabak,
      TaskKind.sabqi => l.sabqi,
      TaskKind.manzil => l.manzil,
      _ => l.reading,
    };
    return FutureBuilder(
      future: tasks,
      builder: (context, s) {
        if (s.hasError) return Text(l.unavailable);
        if (!s.hasData) return const LinearProgressIndicator();
        final rows = s.requireData.map(StudentTask.fromJson).toList();
        final open = rows.where(
          (r) =>
              r.kind == kind &&
              r.status != TaskStatus.done &&
              r.gradedInSession == null,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: DropdownButtonFormField<TaskKind>(
                initialValue: kind,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.lessonTaskKind),
                items: [
                  for (final value in [
                    TaskKind.sabak,
                    TaskKind.sabqi,
                    TaskKind.manzil,
                  ])
                    DropdownMenuItem(value: value, child: Text(label(value))),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => kind = v);
                },
              ),
            ),
            if (open.isEmpty)
              Padding(padding: const EdgeInsets.all(12), child: Text(l.noTask)),
            for (final task in open)
              ListTile(
                title: Text(rangeReference(l, task.fromWord, task.toWord)),
                onTap: () => widget.onSelect(task),
                trailing: const Icon(LucideIcons.bookOpen),
              ),
          ],
        );
      },
    );
  }
}

class HifzToday extends StatelessWidget {
  final Student student;
  const HifzToday({super.key, required this.student, this.family = true});
  final bool family;
  @override
  Widget build(BuildContext c) {
    final l = AppLocalizations.of(c)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.hifz)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(l.today, style: Theme.of(c).textTheme.headlineSmall),
          const SizedBox(height: 14),
          HifzLessonParts(
            studentId: student.id,
            onSelect: (task) async {
              await QuranData.load();
              final layout = await preferredReadingEdition(
                student.id,
                student.mushafLayout,
              );
              final page = QuranData.pageOf(task.fromWord, layout);
              if (c.mounted) {
                await Navigator.push(
                  c,
                  MaterialPageRoute(
                    builder: (ctx) => ReadingTimer(
                      child: ReaderScreen(
                        title: rangeReference(l, task.fromWord, task.toWord),
                        page: page,
                        wordId: task.fromWord,
                        rangeEnd: task.toWord,
                        layout: layout,
                        onLayoutChanged: family
                            ? (next) => saveReadingEdition(student.id, next)
                            : null,
                        highlights: {
                          task.fromWord: WordHighlight.start,
                          task.toWord: WordHighlight.end,
                        },
                      ),
                    ),
                  ),
                );
              }
            },
          ),
          const Divider(),
          Text(l.memorised, style: Theme.of(c).textTheme.headlineSmall),
          FutureBuilder(
            future: Supabase.instance.client
                .from('tasks')
                .select()
                .eq('student_id', student.id)
                .eq('kind', 'sabak')
                .eq('status', 'done')
                .order('created_at'),
            builder: (ctx, s) {
              if (s.hasError) return Text(l.unavailable);
              if (!s.hasData) return const LinearProgressIndicator();
              if (s.requireData.isEmpty) return Text(l.noMemorised);
              return Column(
                children: [
                  for (final row in s.requireData)
                    ListTile(
                      leading: const Icon(LucideIcons.check),
                      title: Text('${row["from_word"]} – ${row["to_word"]}'),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
