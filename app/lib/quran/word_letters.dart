import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../l10n/word_letter_strings.dart';

/// Keeps native text-range selection for connected script. The individual
/// Unicode controls also let a learner copy a combining mark on its own.
Future<void> showWordLetters(
  BuildContext context,
  String text, {
  String? fontFamily,
}) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _WordLetters(text: text, fontFamily: fontFamily),
);

class _WordLetters extends StatefulWidget {
  const _WordLetters({required this.text, this.fontFamily});
  final String text;
  final String? fontFamily;

  @override
  State<_WordLetters> createState() => _WordLettersState();
}

class _WordLettersState extends State<_WordLetters> {
  int? index;

  @override
  Widget build(BuildContext context) {
    final letters = widget.text.runes.toList(growable: false);
    final labels = AppLocalizations.of(context)!;
    final selected = index;
    final selectedText = selected == null
        ? widget.text
        : String.fromCharCode(letters[selected]);
    final colors = context.colors;
    final style = TextStyle(fontFamily: widget.fontFamily, fontSize: 32);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            readerSelectLetters(context),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          SelectableText(
            widget.text,
            textDirection: TextDirection.rtl,
            style: style,
          ),
          const SizedBox(height: 16),
          Wrap(
            textDirection: TextDirection.rtl,
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < letters.length; i++)
                ChoiceChip(
                  showCheckmark: false,
                  backgroundColor: colors.surface2,
                  selectedColor: colors.accentSoft,
                  side: BorderSide(
                    color: selected == i ? colors.accent : colors.line,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(MadrasaRadius.button),
                  ),
                  label: Text(
                    String.fromCharCode(letters[i]),
                    style: style.copyWith(color: colors.ink),
                  ),
                  tooltip:
                      'U+${letters[i].toRadixString(16).toUpperCase().padLeft(4, '0')}',
                  selected: selected == i,
                  onSelected: (active) {
                    HapticFeedback.selectionClick();
                    setState(() => index = active ? i : null);
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: selectedText));
              if (context.mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.copy_outlined),
            label: Text(labels.copy),
          ),
        ],
      ),
    );
  }
}
