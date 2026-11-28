import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../quran/printed_art.dart';
import '../quran/quran_data.dart';

/// Uses the same edition artwork as the reader for a recorded word. Always
/// sits beside its readable ayah reference, so it adds nothing for screen
/// readers; when the artwork is unavailable it shows a plain book icon.
class RecordWord extends StatelessWidget {
  const RecordWord({super.key, required this.wordId, required this.layout});
  final String wordId;
  final MushafLayout layout;

  static const width = 80.0, height = 40.0;

  @override
  Widget build(BuildContext context) {
    final number = QuranData.pageOf(wordId, layout);
    final fallback = Icon(LucideIcons.bookOpen, color: context.colors.ink3);
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: number == 0
            ? fallback
            : FutureBuilder<PrintedPage>(
                future: QuranData.page(number, layout),
                builder: (context, snapshot) {
                  final page = snapshot.data;
                  final word = page?.words
                      .where((w) => w.id == wordId)
                      .firstOrNull;
                  if (word != null) return PrintedWord(page: page!, word: word);
                  return snapshot.hasError || page != null
                      ? fallback
                      : const SizedBox.shrink();
                },
              ),
      ),
    );
  }
}
