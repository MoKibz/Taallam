import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../l10n/teacher_action_strings.dart';
import 'update_templates.dart';

enum LessonUpdateOutcome { saved, sent }

class ReviewUpdate extends StatefulWidget {
  const ReviewUpdate({
    super.key,
    required this.initialLanguage,
    required this.initialBody,
    required this.initialSimple,
    required this.pupilName,
    required this.linkedGuardians,
    required this.onSaveDraft,
    required this.onApprove,
  });

  final String initialLanguage;
  final String initialBody;
  final String initialSimple;
  final String pupilName;
  final List<String> linkedGuardians;
  final Future<void> Function(String, UpdateText) onSaveDraft;
  final Future<void> Function(String, UpdateText) onApprove;

  @override
  State<ReviewUpdate> createState() => _ReviewState();
}

class _ReviewState extends State<ReviewUpdate> {
  late String language = widget.initialLanguage;
  bool simple = false, confirmed = false, sending = false, failed = false;
  final edits = <String, UpdateText>{};
  late final fullText = TextEditingController(text: widget.initialBody);
  late final simpleText = TextEditingController(text: widget.initialSimple);

  UpdateText get wording =>
      (body: fullText.text.trim(), simple: simpleText.text.trim());
  bool get hasGuardian => widget.linkedGuardians.isNotEmpty;
  bool get canSave => !sending;
  bool get canSend =>
      !sending &&
      hasGuardian &&
      wording.body.isNotEmpty &&
      (simple ? wording.simple.isNotEmpty : true) &&
      (language == 'en' || confirmed);

  void select(String value) {
    if (language == value) return;
    edits[language] = wording;
    final next = edits[value] ??
        (value == widget.initialLanguage
            ? (body: widget.initialBody, simple: widget.initialSimple)
            : (body: '', simple: ''));
    setState(() {
      language = value;
      fullText.text = next.body;
      simpleText.text = next.simple;
      confirmed = false;
      failed = false;
    });
  }

  Future<void> saveDraft() async {
    if (!canSave) return;
    await _run(() => widget.onSaveDraft(language, wording), LessonUpdateOutcome.saved);
  }

  Future<void> send() async {
    if (!canSend) return;
    await _run(() async {
      // Persist the teacher's wording first. A failed send leaves the authored
      // draft available for another explicit approval attempt.
      await widget.onSaveDraft(language, wording);
      await widget.onApprove(language, wording);
    }, LessonUpdateOutcome.sent);
  }

  Future<void> _run(
    Future<void> Function() action,
    LessonUpdateOutcome outcome,
  ) async {
    setState(() {
      sending = true;
      failed = false;
    });
    try {
      await action();
      if (mounted) Navigator.pop(context, outcome);
    } catch (_) {
      if (mounted) {
        setState(() {
          sending = false;
          failed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    fullText.dispose();
    simpleText.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final labels = TeacherActionStrings.of(context);
    final audience = labels.audience(widget.pupilName, widget.linkedGuardians);
    return Scaffold(
      appBar: AppBar(title: Text(l.familyReviewTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(audience, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Text(labels.blankFeedback),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: language,
              decoration: InputDecoration(labelText: l.language),
              items: [
                for (final code in ['en', 'ur', 'ar'])
                  DropdownMenuItem(
                    value: code,
                    child: Text(languageName(l, code)),
                  ),
              ],
              onChanged: sending ? null : (v) => select(v!),
            ),
            if (language != 'en')
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(labels.noTranslation),
              ),
            SwitchListTile.adaptive(
              title: Text(l.familySimple),
              contentPadding: EdgeInsets.zero,
              value: simple,
              onChanged: sending
                  ? null
                  : (value) => setState(() {
                      simple = value;
                      confirmed = false;
                    }),
            ),
            TextField(
              key: ValueKey((language, simple)),
              controller: simple ? simpleText : fullText,
              textDirection: messageDirection(language),
              minLines: 3,
              maxLines: null,
              enabled: !sending,
              style: simple ? Theme.of(context).textTheme.titleLarge : null,
              decoration: InputDecoration(
                labelText: simple ? l.familySimple : l.familyFull,
                hintText: '',
              ),
              onChanged: (_) => setState(() {
                confirmed = false;
                failed = false;
              }),
            ),
            if (language != 'en')
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(labels.confirmLanguage),
                value: confirmed,
                onChanged: !sending && wording.body.isNotEmpty
                    ? (value) => setState(() => confirmed = value ?? false)
                    : null,
              ),
            if (!hasGuardian)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(labels.noRecipient),
              ),
            const SizedBox(height: 20),
            if (failed) Text(l.failedAction),
            OutlinedButton(
              onPressed: canSave ? saveDraft : null,
              child: Text(labels.draft),
            ),
            FilledButton.icon(
              onPressed: canSend ? send : null,
              icon: const Icon(LucideIcons.check),
              label: Text(labels.send),
            ),
          ],
        ),
      ),
    );
  }
}
