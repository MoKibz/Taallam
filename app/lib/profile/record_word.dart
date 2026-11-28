import 'package:flutter/material.dart';
import '../models/models.dart';
import '../quran/printed_art.dart';
import '../quran/quran_data.dart';

/// Uses the same edition artwork as the reader for a recorded word.
class RecordWord extends StatelessWidget {
  const RecordWord({super.key, required this.wordId, required this.layout});
  final String wordId;
  final MushafLayout layout;

  @override
  Widget build(BuildContext context) {
    final number = QuranData.pageOf(wordId, layout);
    if (number == 0) return Text(wordId);
    return SizedBox(
      width: 80,
      height: 40,
      child: FutureBuilder<PrintedPage>(
        future: QuranData.page(number),
        builder: (context, snapshot) {
          final page = snapshot.data;
          final word = page?.words.where((w) => w.id == wordId).firstOrNull;
          if (page == null || word == null) return Text(wordId);
          return PrintedWord(page: page, word: word);
        },
      ),
    );
  }
}
