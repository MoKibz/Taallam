import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
      if (mounted) setState(() => rows = load());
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
    return Scaffold(
      appBar: AppBar(title: Text(admin ? l.joinRequests : l.findMadrasa)),
      body: FutureBuilder(
        future: rows,
        builder: (c, s) {
          if (s.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => rows = load()),
                child: Text(l.retry),
              ),
            );
          }
          if (!s.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.requireData.isEmpty) return Center(child: Text(l.noEntries));
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              for (final row in s.requireData)
                ListTile(
                  title: Text(
                    (admin ? row['student_name'] : row['name']) as String,
                  ),
                  subtitle: admin
                      ? null
                      : Text(
                          [
                            row['country'],
                            ...(row['languages'] as List),
                          ].join(' · '),
                        ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => choose(row),
                ),
            ],
          );
        },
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

  Future<void> submit() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await db.rpc(
        'accept_transfer_invite',
        params: {
          'p_student': widget.student.id,
          'p_previous': previous,
          'p_code': code.text.trim(),
        },
      );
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
      appBar: AppBar(title: Text(l.moveTeacher)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            widget.student.fullName,
            style: Theme.of(c).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: code,
            decoration: InputDecoration(labelText: l.inviteCode),
          ),
          FutureBuilder(
            future: contacts,
            builder: (c, s) {
              if (s.hasError) return Text(l.failedAction);
              if (!s.hasData) return const LinearProgressIndicator();
              return DropdownButtonFormField<String>(
                decoration: InputDecoration(labelText: l.replacingTeacher),
                items: [
                  for (final t in s.data as List)
                    if (t['assignment_id'] != null)
                      DropdownMenuItem(
                        value: t['assignment_id'] as String,
                        child: Text(t['full_name']),
                      ),
                ],
                onChanged: (v) => setState(() => previous = v),
              );
            },
          ),
          CheckboxListTile(
            title: Text(l.confirmTransfer),
            value: consented,
            onChanged: (v) => setState(() => consented = v ?? false),
          ),
          if (failed) Text(l.failedAction),
          FilledButton(
            onPressed: consented && previous != null && !busy ? submit : null,
            child: Text(l.moveTeacher),
          ),
        ],
      ),
    );
  }
}
