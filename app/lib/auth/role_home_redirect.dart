import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';
import '../data/repositories.dart';
import '../l10n/app_localizations.dart';

class RoleHome extends StatefulWidget {
  final bool family;
  const RoleHome({super.key, required this.family});
  @override
  State<RoleHome> createState() => _RoleHomeState();
}

class _RoleHomeState extends State<RoleHome> {
  final client = Supabase.instance.client;
  late Future<(Profile, List<Student>)> home = load();
  Future<(Profile, List<Student>)> load() async {
    final repo = PlatformRepositories(client);
    final profile = (await repo.profileById(client.auth.currentUser!.id))!;
    final pupils = profile.role == UserRole.teacher
        ? await repo.studentsForTeacher(profile.id)
        : (await client.from('students').select().order('full_name'))
              .map(Student.fromJson)
              .toList();
    return (profile, pupils);
  }

  @override
  Widget build(BuildContext c) {
    final l = AppLocalizations.of(c)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.title),
        actions: [
          TextButton(
            onPressed: () => client.auth.signOut(),
            child: Text(l.signOut),
          ),
        ],
      ),
      body: FutureBuilder(
        future: home,
        builder: (context, s) {
          if (s.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => home = load()),
                child: Text('${l.unavailable}  ${l.retry}'),
              ),
            );
          }
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final (profile, pupils) = s.requireData;
          final familyRole =
              profile.role == UserRole.parent ||
              profile.role == UserRole.student;
          if (widget.family != familyRole) {
            return Center(child: Text(l.wrongApp));
          }
          final section = switch (profile.role) {
            UserRole.parent => l.children,
            UserRole.student => l.record,
            _ => l.pupils,
          };
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
            children: [
              Text(profile.fullName, style: Theme.of(c).textTheme.titleMedium),
              const SizedBox(height: 12),
              Text(
                section,
                style: const TextStyle(fontFamily: 'Georgia', fontSize: 40),
              ),
              const SizedBox(height: 24),
              if (pupils.isEmpty) Text(l.empty),
              for (final pupil in pupils) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(pupil.fullName),
                  subtitle: Text(switch (pupil.track) {
                    StudentTrack.reading => l.reading,
                    StudentTrack.hifz => l.hifz,
                    StudentTrack.both => l.both,
                  }),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    c,
                    MaterialPageRoute(
                      builder: (_) => RecordScreen(
                        pupil: pupil,
                        student: profile.role == UserRole.student,
                      ),
                    ),
                  ),
                ),
                const Divider(),
              ],
            ],
          );
        },
      ),
    );
  }
}

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key, required this.pupil, required this.student});
  final Student pupil;
  final bool student;
  @override
  State<RecordScreen> createState() => _RecordState();
}

class _RecordState extends State<RecordScreen> {
  final client = Supabase.instance.client;
  late final tasks = client
      .from('tasks')
      .select()
      .eq('student_id', widget.pupil.id)
      .eq('status', 'set')
      .order('created_at');
  @override
  Widget build(BuildContext c) {
    final l = AppLocalizations.of(c)!;
    return Scaffold(
      appBar: AppBar(title: Text(widget.pupil.fullName)),
      body: FutureBuilder(
        future: tasks,
        builder: (c, s) {
          if (s.hasError) return Center(child: Text(l.unavailable));
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(28),
            children: [
              Text(
                l.today,
                style: const TextStyle(fontSize: 32, fontFamily: 'Georgia'),
              ),
              const SizedBox(height: 16),
              if (s.requireData.isEmpty) Text(l.noTask),
              for (final row in s.requireData)
                ListTile(
                  title: Text('${row["from_word"]} – ${row["to_word"]}'),
                  subtitle: Text(l.range),
                ),
            ],
          );
        },
      ),
    );
  }
}
