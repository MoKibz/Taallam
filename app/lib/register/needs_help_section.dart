import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../quran/quran_data.dart';
import '../quran/references.dart';

class NeedsHelpSection extends StatefulWidget {
  const NeedsHelpSection({super.key, this.onStudentTap});
  final ValueChanged<Student>? onStudentTap;
  @override
  State<NeedsHelpSection> createState() => _NeedsHelpSectionState();
}

class _NeedsHelpSectionState extends State<NeedsHelpSection> {
  late Future<List<Map<String, dynamic>>> rows = load();
  Future<List<Map<String, dynamic>>> load() async {
    await QuranData.load();
    return await Supabase.instance.client
        .from('needs_help')
        .select()
        .order('repeated_word_count', ascending: false)
        .order('full_name');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.needsHelp, style: Theme.of(context).textTheme.titleLarge),
        FutureBuilder(
          future: rows,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return TextButton(
                onPressed: () => setState(() => rows = load()),
                child: Text(l.retry),
              );
            }
            if (!snapshot.hasData) return const LinearProgressIndicator();
            if (snapshot.requireData.isEmpty) return Text(l.noHelpFlags);
            return Column(
              children: [
                for (final row in snapshot.requireData)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(LucideIcons.graduationCap),
                    title: Text(row['full_name'] as String),
                    subtitle: Text(
                      [
                        if (row['example_word'] != null)
                          [
                            verseReference(l, row['example_word'] as String),
                            l.wordInLessons(row['example_count'] as int),
                          ].join(' · '),
                        if (row['missed_lesson'] == true) l.missedLesson,
                        if (row['repeat_tasks'] == true) l.repeatTasks,
                      ].join('\n'),
                    ),
                    onTap: widget.onStudentTap == null
                        ? null
                        : () async {
                            widget.onStudentTap!(Student.fromJson(row));
                          },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
