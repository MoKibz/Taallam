import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme.dart';
import '../data/repositories.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../quran/recap.dart';
import '../l10n/recap_strings.dart';
import '../l10n/student_navigation_strings.dart';
import 'student_home.dart';

class StudentFinished extends StatefulWidget {
  const StudentFinished({
    super.key,
    required this.studentId,
    required this.sessionId,
    this.onDone,
  });
  final String studentId, sessionId;
  final VoidCallback? onDone;
  @override
  State<StudentFinished> createState() => _StudentFinishedState();
}

class _StudentFinishedState extends State<StudentFinished> {
  Future<(StudentTask?, MushafLayout)> load() async {
    final db = Supabase.instance.client;
    final (all, row) = await (
      PlatformRepositories(db).tasksForStudent(widget.studentId),
      db.from('students').select().eq('id', widget.studentId).single(),
    ).wait;
    final layout = Student.fromJson(row).mushafLayout;
    final tasks = all.where((t) => t.status == TaskStatus.set).toList()
      ..sort((a, b) {
        if ((a.setInSession == widget.sessionId) !=
            (b.setInSession == widget.sessionId)) {
          return a.setInSession == widget.sessionId ? -1 : 1;
        }
        return (a.dueDate ?? a.createdAt).compareTo(b.dueDate ?? b.createdAt);
      });
    return (tasks.firstOrNull, layout);
  }

  late var data = load();
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(MadrasaSpace.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: context.colors.accentSoft,
                    child: Icon(
                      LucideIcons.check,
                      size: 34,
                      color: context.colors.accent,
                    ),
                  ),
                  const SizedBox(height: MadrasaSpace.lg),
                  Text(
                    l.homeFinished,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: MadrasaSpace.xl),
                  FutureBuilder(
                    future: data,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return TextButton(
                          onPressed: () => setState(() {
                            data = load();
                          }),
                          child: Text(l.retry),
                        );
                      }
                      if (!snap.hasData) return const LinearProgressIndicator();
                      final (task, layout) = snap.requireData;
                      final p = task == null ? null : taskPassage(l, task);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Card(
                            margin: EdgeInsets.zero,
                            child: ListTile(
                              title: Text(
                                l.lessonNext,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              subtitle: Text(
                                p == null ? l.noTask : '${p.$1} · ${p.$2}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ),
                          ListTile(
                            leading: const Icon(LucideIcons.rotateCcw),
                            title: Text(RecapStrings.of(context).title),
                            subtitle: Text(RecapStrings.of(context).homeHint),
                            trailing: const Icon(LucideIcons.chevronRight),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => PupilRecap(
                                  load: () => loadPupilRecap(
                                    widget.studentId,
                                    layout,
                                    sessionId: widget.sessionId,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: MadrasaSpace.xl),
                  FilledButton(
                    onPressed:
                        widget.onDone ?? () => Navigator.of(context).pop(),
                    child: Text(
                      StudentNavigationStrings.of(context).backToHome,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
