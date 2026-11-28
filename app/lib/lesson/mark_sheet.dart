import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import '../quran/printed_art.dart';
import '../quran/quran_data.dart';
import '../models/models.dart';

class MarkSheet extends StatefulWidget {
  const MarkSheet({
    super.key,
    required this.word,
    required this.page,
    this.layout = MushafLayout.madani15,
  });
  final String word;
  final MushafLayout layout;
  final int page;
  @override
  State<MarkSheet> createState() => _MarkState();
}

class _MarkState extends State<MarkSheet> {
  final note = TextEditingController();
  final noteFocus = FocusNode();
  bool editing = false;
  @override
  void dispose() {
    note.dispose();
    noteFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final types = [
      ('tajweed', l.lessonTajweed, LucideIcons.audioLines),
      ('pronunciation', l.lessonPronunciation, LucideIcons.speech),
      ('forgot', l.lessonForgot, LucideIcons.ellipsis),
      ('wrong_word', l.lessonWrongWord, LucideIcons.arrowLeftRight),
      ('stop', l.lessonStop, LucideIcons.circlePause),
    ];
    void select(int index) => Navigator.pop(context, <String, dynamic>{
      'word_id': widget.word,
      'type': types[index].$1,
      'note': note.text.trim().isEmpty ? null : note.text.trim(),
    });
    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent || noteFocus.hasFocus) {
          return KeyEventResult.ignored;
        }
        final index = const [
          LogicalKeyboardKey.digit1,
          LogicalKeyboardKey.digit2,
          LogicalKeyboardKey.digit3,
          LogicalKeyboardKey.digit4,
          LogicalKeyboardKey.digit5,
        ].indexOf(event.logicalKey);
        if (index < 0) return KeyEventResult.ignored;
        select(index);
        return KeyEventResult.handled;
      },
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FutureBuilder(
                future: QuranData.page(widget.page, widget.layout),
                builder: (context, s) {
                  final page = s.data;
                  final word = page?.words
                      .where((item) => item.id == widget.word)
                      .firstOrNull;
                  return Column(
                    children: [
                      if (page != null && word != null)
                        SizedBox(
                          width: 100,
                          height: 48,
                          child: PrintedWord(page: page, word: word),
                        ),
                      Text(
                        widget.word,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < types.length; i++)
                ListTile(
                  key: ValueKey('mark-type-${types[i].$1}'),
                  leading: Icon(types[i].$3),
                  title: Text(types[i].$2),
                  trailing: MediaQuery.sizeOf(context).width >= 840
                      ? Text('${i + 1}')
                      : null,
                  onTap: () => select(i),
                ),
              if (editing)
                TextField(
                  controller: note,
                  focusNode: noteFocus,
                  autofocus: true,
                  decoration: InputDecoration(labelText: l.lessonNote),
                )
              else
                TextButton.icon(
                  onPressed: () => setState(() => editing = true),
                  icon: const Icon(LucideIcons.plus),
                  label: Text(l.lessonAddNote),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
