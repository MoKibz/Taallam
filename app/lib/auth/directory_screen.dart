import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/shell/shell.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import 'onboarding.dart';

class DirectoryScreen extends StatefulWidget {
  final UserRole role;
  const DirectoryScreen({super.key, required this.role});
  @override
  State<DirectoryScreen> createState() => _DirectoryState();
}

class _DirectoryState extends State<DirectoryScreen> {
  final db = Supabase.instance.client;
  late final admin = widget.role == UserRole.admin;
  late Future<List<Map<String, dynamic>>> rows = load();
  Future<List<Map<String, dynamic>>> load() async => admin
      ? await db
            .from('join_requests')
            .select()
            .eq('status', 'pending')
            .order('created_at')
      : await db
            .from('organisations')
            .select()
            .eq('kind', 'madrasa')
            .order('name');
  Future<void> choose(Map<String, dynamic> row) async {
    final l = AppLocalizations.of(context)!;
    try {
      if (admin) {
        final staff = await db.rpc('teaching_staff') as List;
        if (!mounted) return;
        final choice = await showDialog<String>(
          context: context,
          builder: (c) => SimpleDialog(
            title: Text(l.selectTeacher),
            children: [
              for (final t in staff)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(c, t['id'] as String),
                  child: Text(t['full_name']),
                ),
              SimpleDialogOption(
                onPressed: () => Navigator.pop(c, ''),
                child: Text(l.decline),
              ),
            ],
          ),
        );
        if (choice == null) return;
        String track = 'reading';
        if (choice.isNotEmpty && mounted) {
          final selected = await showDialog<String>(
            context: context,
            builder: (c) => SimpleDialog(
              title: Text(l.track),
              children: [
                for (final e in {
                  'reading': l.reading,
                  'hifz': l.hifz,
                  'both': l.both,
                }.entries)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(c, e.key),
                    child: Text(e.value),
                  ),
              ],
            ),
          );
          if (selected == null) return;
          track = selected;
        }
        final code = await db.rpc(
          'review_request',
          params: {
            'p_request': row['id'],
            'p_teacher': choice.isEmpty ? null : choice,
            'p_track': track,
            'p_accept': choice.isNotEmpty,
          },
        );
        if (mounted && code != null) {
          await showShareCode(context, code as String);
        }
      } else {
        var name = '';
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(row['name']),
            content: TextField(
              decoration: InputDecoration(labelText: l.pupilName),
              onChanged: (v) => name = v,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text(l.requestPlace),
              ),
            ],
          ),
        );
        if (ok != true || name.trim().isEmpty) return;
        await db.from('join_requests').insert({
          'org_id': row['id'],
          'parent_id': db.auth.currentUser!.id,
          'student_name': name.trim(),
        });
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l.requestedPlace)));
        }
      }
      if (mounted) {
        setState(() {
          rows = load();
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.failedAction)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final body = FutureBuilder(
      future: rows,
      builder: (c, s) {
        if (s.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() {
                rows = load();
              }),
              child: Text(l.retry),
            ),
          );
        }
        if (!s.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (s.requireData.isEmpty) {
          return EmptyState(
            icon: admin ? LucideIcons.inbox : LucideIcons.mosque,
            title: l.noEntries,
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            MadrasaSpace.lg,
            MadrasaSpace.sm,
            MadrasaSpace.lg,
            MadrasaSpace.xl,
          ),
          children: [
            for (final row in s.requireData)
              ShellRow(
                title: (admin ? row['student_name'] : row['name']) as String,
                subtitle: admin
                    ? null
                    : [
                        row['country'],
                        ...(row['languages'] as List),
                      ].join(' · '),
                onTap: () => choose(row),
              ),
          ],
        );
      },
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              back: true,
              title: admin ? l.joinRequests : l.findMadrasa,
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class TransferScreen extends StatefulWidget {
  final Student student;
  const TransferScreen({super.key, required this.student});
  @override
  State<TransferScreen> createState() => _TransferState();
}

class _TransferState extends State<TransferScreen> {
  final db = Supabase.instance.client, code = TextEditingController();
  late final contacts = db.rpc(
    'student_contacts',
    params: {'p_student': widget.student.id},
  );
  String? previous;
  bool busy = false, failed = false, consented = false;
  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> submit(String? replaced) async {
    await act(
      () => db.rpc(
        'accept_transfer_invite',
        params: {
          'p_student': widget.student.id,
          'p_previous': replaced,
          'p_code': code.text.trim(),
        },
      ),
    );
  }

  Future<void> stop(String assignment) async {
    final l = AppLocalizations.of(context)!;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.stopLessons),
        content: Text(l.stopLessonsDetail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(MaterialLocalizations.of(c).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.stopLessons),
          ),
        ],
      ),
    );
    if (accepted == true && mounted) {
      await act(
        () => db.rpc(
          'stop_teaching_assignment',
          params: {'p_assignment': assignment},
        ),
      );
    }
  }

  Future<void> act(Future<dynamic> Function() request) async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await request();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final l = AppLocalizations.of(c)!;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(back: true, title: l.manageTeachers),
            Expanded(
              child: FutureBuilder(
                future: contacts,
                builder: (c, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text(l.failedAction));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final teachers = (snapshot.requireData as List)
                      .where((t) => t['assignment_id'] != null)
                      .toList();
                  final selected =
                      previous ??
                      (teachers.length == 1
                          ? teachers.single['assignment_id'] as String
                          : null);
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(
                      MadrasaSpace.lg,
                      MadrasaSpace.sm,
                      MadrasaSpace.lg,
                      MadrasaSpace.xl,
                    ),
                    children: [
                      Text(
                        widget.student.fullName,
                        style: Theme.of(c).textTheme.titleLarge,
                      ),
                      if (teachers.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: selected,
                          decoration: InputDecoration(
                            labelText: l.replacingTeacher,
                          ),
                          items: [
                            for (final t in teachers)
                              DropdownMenuItem(
                                value: t['assignment_id'] as String,
                                child: Text(t['full_name']),
                              ),
                          ],
                          onChanged: busy
                              ? null
                              : (v) => setState(() => previous = v),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            onPressed: selected == null || busy
                                ? null
                                : () => stop(selected),
                            child: Text(l.stopLessons),
                          ),
                        ),
                        const Divider(),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        l.moveTeacher,
                        style: Theme.of(c).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: code,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(labelText: l.inviteCode),
                      ),
                      CheckboxListTile(
                        title: Text(
                          teachers.isEmpty
                              ? l.shareWithTeacher
                              : l.confirmTransfer,
                        ),
                        value: consented,
                        onChanged: busy
                            ? null
                            : (v) => setState(() => consented = v ?? false),
                      ),
                      if (failed) Text(l.failedAction),
                      FilledButton(
                        onPressed:
                            consented &&
                                code.text.trim().isNotEmpty &&
                                !busy &&
                                (teachers.isEmpty || selected != null)
                            ? () => submit(selected)
                            : null,
                        child: Text(l.continueAction),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
