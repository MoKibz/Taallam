import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

class MarkSheet extends StatefulWidget {
  const MarkSheet({super.key, required this.word});
  final String word;
  @override
  State<MarkSheet> createState() => _MarkState();
}

class _MarkState extends State<MarkSheet> {
  final note = TextEditingController();
  String? type;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final types = {
      'tajweed': l.lessonTajweed,
      'pronunciation': l.lessonPronunciation,
      'forgot': l.lessonForgot,
      'wrong_word': l.lessonWrongWord,
      'stop': l.lessonStop,
    };
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.lessonMistake,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(widget.word),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final item in types.entries)
                  ChoiceChip(
                    label: Text(item.value),
                    selected: type == item.key,
                    onSelected: (_) => setState(() => type = item.key),
                  ),
              ],
            ),
            TextField(
              controller: note,
              decoration: InputDecoration(labelText: l.lessonNote),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: type == null
                  ? null
                  : () => Navigator.pop(context, <String, dynamic>{
                      'word_id': widget.word,
                      'type': type,
                      'note': note.text.trim().isEmpty
                          ? null
                          : note.text.trim(),
                    }),
              child: Text(l.lessonSaveMark),
            ),
          ],
        ),
      ),
    );
  }
}
