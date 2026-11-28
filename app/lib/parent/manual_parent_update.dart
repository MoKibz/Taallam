import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../l10n/app_localizations.dart';
import '../l10n/teacher_action_strings.dart';
import '../models/models.dart';
import 'update_templates.dart';
import 'update_store.dart';

enum UpdateOutcome { saved, sent, discarded }

class ManualParentUpdate extends StatefulWidget {
  const ManualParentUpdate({
    super.key,
    required this.pupils,
    required this.guardianNamesByPupil,
    required this.save,
    required this.approve,
    this.existing,
    this.initialPupil,
  });
  final List<Student> pupils;
  final Map<String, List<String>> guardianNamesByPupil;
  final Student? initialPupil;
  final ParentMessage? existing;
  final Future<void> Function(
    String id,
    String pupil,
    String language,
    String body,
  )
  save;
  final Future<void> Function(String id, String language, String body) approve;
  @override
  State<ManualParentUpdate> createState() => _ManualState();
}

class _ManualState extends State<ManualParentUpdate> {
  late final messageId = widget.existing?.id ?? const Uuid().v4();
  late final body = TextEditingController(text: widget.existing?.body);
  late String language = widget.existing?.language ?? 'en';
  late String? student =
      widget.existing?.studentId ??
      widget.initialPupil?.id ??
      (widget.pupils.length == 1 ? widget.pupils.first.id : null);
  bool busy = false, failed = false;
  List<String> get guardians =>
      widget.guardianNamesByPupil[student] ?? const [];

  Future<void> commit(bool send) async {
    final id = student, text = body.text.trim();
    if (busy || id == null || (send && guardians.isEmpty) || text.isEmpty) {
      return;
    }
    final labels = TeacherActionStrings.of(context);
    final pupil = widget.pupils.firstWhere((s) => s.id == id);
    final audience = labels.audience(pupil.fullName, guardians);
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      if (send) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (d) => AlertDialog(
            title: Text(audience),
            content: SingleChildScrollView(child: Text(text)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: Text(MaterialLocalizations.of(d).cancelButtonLabel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: Text(labels.send),
              ),
            ],
          ),
        );
        if (ok != true || !mounted) return;
      }
      await widget.save(messageId, id, language, text);
      if (send) await widget.approve(messageId, language, text);
      if (mounted) {
        Navigator.pop(context, send ? UpdateOutcome.sent : UpdateOutcome.saved);
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final l = AppLocalizations.of(c)!, labels = TeacherActionStrings.of(c);
    final enabled = !busy && student != null && body.text.trim().isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(labels.write)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DropdownButtonFormField<String>(
              initialValue: student,
              isExpanded: true,
              decoration: InputDecoration(labelText: labels.pupil),
              items: [
                for (final s in widget.pupils)
                  DropdownMenuItem(value: s.id, child: Text(s.fullName)),
              ],
              onChanged: busy || widget.existing != null
                  ? null
                  : (v) => setState(() => student = v),
            ),
            if (student != null) ...[
              const SizedBox(height: 8),
              Text(
                labels.audience(
                  widget.pupils.firstWhere((s) => s.id == student).fullName,
                  guardians,
                ),
                style: Theme.of(c).textTheme.bodyMedium,
              ),
              if (guardians.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(labels.noRecipient),
                ),
            ],
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: language,
              decoration: InputDecoration(labelText: l.language),
              items: [
                for (final lang in ['en', 'ar', 'ur'])
                  DropdownMenuItem(
                    value: lang,
                    child: Text(languageName(l, lang)),
                  ),
              ],
              onChanged: busy
                  ? null
                  : (v) {
                      if (v != null) setState(() => language = v);
                    },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: body,
              enabled: !busy,
              minLines: 4,
              maxLines: 10,
              maxLength: 4000,
              decoration: InputDecoration(labelText: labels.manual),
              onChanged: (_) => setState(() {}),
            ),
            Text(labels.blankFeedback),
            Text(labels.privateDraft),
            if (failed) Text(l.failedAction),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: enabled ? () => commit(false) : null,
              child: Text(labels.draft),
            ),
            OutlinedButton(
              onPressed: enabled && guardians.isNotEmpty
                  ? () => commit(true)
                  : null,
              child: Text(labels.preview),
            ),
          ],
        ),
      ),
    );
  }
}

Future<UpdateOutcome?> openManualUpdate(
  BuildContext context,
  FamilyUpdateStore store,
  List<Student> pupils, {
  Student? initialPupil,
  ParentMessage? existing,
}) async {
  final targets = pupils.map((pupil) => pupil.id).toSet();
  final navigator = Navigator.of(context);
  if (existing != null) targets.add(existing.studentId);
  final loaded = await Future.wait(
    targets.map((id) async => MapEntry(id, await store.guardianNames(id))),
  );
  if (!context.mounted) return null;
  return navigator.push(
    MaterialPageRoute(
      builder: (_) => ManualParentUpdate(
        pupils: pupils,
        guardianNamesByPupil: Map.fromEntries(loaded),
        initialPupil: initialPupil,
        existing: existing,
        save: store.saveManual,
        approve: (id, lang, body) =>
            store.send(id, lang, (body: body, simple: body)),
      ),
    ),
  );
}

Future<bool> discardUpdate(
  BuildContext context,
  FamilyUpdateStore store,
  String messageId,
) async {
  final labels = TeacherActionStrings.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(labels.discardQuestion),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(d, false),
          child: Text(MaterialLocalizations.of(d).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(d, true),
          child: Text(labels.discard),
        ),
      ],
    ),
  );
  if (yes != true) return false;
  await store.discard(messageId);
  return true;
}
