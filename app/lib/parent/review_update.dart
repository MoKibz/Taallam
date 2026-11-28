import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import 'update_templates.dart';

class ReviewUpdate extends StatefulWidget {
  const ReviewUpdate({
    super.key,
    required this.requestedLanguage,
    required this.facts,
    required this.onApprove,
  });
  final String requestedLanguage;
  final UpdateFacts facts;
  final Future<void> Function(String, UpdateText) onApprove;
  @override
  State<ReviewUpdate> createState() => _ReviewState();
}

class _ReviewState extends State<ReviewUpdate> {
  String language = 'en';
  bool simple = false, confirmed = false, sending = false, failed = false;
  final edits = <String, UpdateText>{};
  late UpdateText template = widget.facts.render(language);
  late final fullText = TextEditingController(text: template.body);
  late final simpleText = TextEditingController(text: template.simple);

  UpdateText get wording =>
      (body: fullText.text.trim(), simple: simpleText.text.trim());
  bool get bothAuthored =>
      wording.body != template.body && wording.simple != template.simple;
  bool get ready =>
      !sending &&
      wording.body.isNotEmpty &&
      wording.simple.isNotEmpty &&
      (language == 'en' || (bothAuthored && confirmed));

  void select(String value) {
    if (language == value) return;
    edits[language] = wording;
    setState(() {
      language = value;
      template = widget.facts.render(value);
      final text = edits[value] ?? template;
      fullText.text = text.body;
      simpleText.text = text.simple;
      confirmed = false;
      failed = false;
    });
  }

  Future<void> send() async {
    if (!ready) return;
    setState(() {
      sending = true;
      failed = false;
    });
    try {
      await widget.onApprove(language, wording);
      if (mounted) Navigator.pop(context, true);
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
    final wants = widget.requestedLanguage;
    return Scaffold(
      appBar: AppBar(title: Text(l.familyReviewTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (language == 'en' && wants != 'en')
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  {'ur', 'ar'}.contains(wants)
                      ? l.familyFallback(languageName(l, wants))
                      : l.familyUnsupported,
                ),
              ),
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
                child: Text(l.familyPreviewWarning),
              ),
            SwitchListTile.adaptive(
              title: Text(l.familySimple),
              contentPadding: EdgeInsets.zero,
              value: simple,
              onChanged: sending
                  ? null
                  : (value) => setState(() => simple = value),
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
              ),
              onChanged: (_) => setState(() {
                confirmed = false;
                failed = false;
              }),
            ),
            if (language != 'en')
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.familyConfirmWording),
                value: confirmed,
                onChanged: !sending && bothAuthored
                    ? (value) => setState(() => confirmed = value ?? false)
                    : null,
              ),
            const SizedBox(height: 20),
            if (failed) Text(l.failedAction),
            FilledButton.icon(
              onPressed: ready ? send : null,
              icon: const Icon(LucideIcons.check),
              label: Text(l.familyApprove),
            ),
          ],
        ),
      ),
    );
  }
}
