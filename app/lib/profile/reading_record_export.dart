import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../quran/quran_data.dart';
import '../quran/references.dart';
import '../l10n/reader_display_strings.dart';
import 'profile_labels.dart';
import 'student_progress.dart';

/// An offline, printable record of completed passages and their corrections.
Future<Uint8List> readingRecordHtml(
  AppLocalizations l,
  Student student,
  StudentProgress data,
) async {
  await QuranData.load();
  await initializeDateFormatting(l.localeName);
  const escape = HtmlEscape();
  String h(String value) => escape.convert(value);
  final copy = ReaderDisplayStrings(l.localeName.split(RegExp('[-_]')).first);
  final output = StringBuffer('''<!doctype html>
<html lang="${h(l.localeName)}"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>${h(copy.readingRecord)}</title>
<style>
body{max-width:48rem;margin:2rem auto;padding:0 1rem;color:#302418;background:#fffaf0;font:1rem system-ui}
article{border-top:1px solid #b39b79;margin:1.8rem 0}
.ayah{font-size:1.65rem;line-height:2.1}
mark{color:inherit;background:#f4c9ba;border-radius:.18em;padding:.08em}
pre{white-space:pre-wrap;font:inherit}
@media print{body{background:#fff}mark{print-color-adjust:exact}}
</style>
<h1>${h(copy.readingRecord)}</h1><p>${h(student.fullName)}</p>
''');
  final marksByLesson = <String, List<MistakeMark>>{};
  for (final mark in data.marks) {
    (marksByLesson[mark.sessionId] ??= []).add(mark);
  }
  final pages = <int, Map<String, String>>{};
  const edition = MushafLayout.indopak15;
  var hasLessons = false;
  final date = DateFormat.yMMMd(l.localeName);
  for (final lesson in data.sessions.where((row) => row.endedAt != null)) {
    final marks = marksByLesson[lesson.id] ?? [];
    final from = lesson.fromWord;
    final to = lesson.toWord;
    final range =
        from != null && to != null && lesson.attendance != Attendance.absent
        ? QuranData.wordsInRange(from, to)
        : const <String>[];
    if (range.isEmpty && marks.isEmpty) continue;
    hasLessons = true;
    final ids = <String>{...range, ...marks.map((mark) => mark.wordId)}.toList()
      ..sort(compareWordIds);
    final marked = marks.map((mark) => mark.wordId).toSet();
    final verses = <String, List<String>>{};
    for (final id in ids) {
      final page = QuranData.pageOf(id, edition);
      if (page == 0) continue;
      final words = pages[page] ??= await QuranData.indopakTextOnPage(page);
      final word = words[id];
      if (word == null) continue;
      final verse = id.substring(0, id.lastIndexOf(':'));
      (verses[verse] ??= []).add(
        marked.contains(id) ? '<mark>${h(word)}</mark>' : h(word),
      );
    }
    output.write(
      '<article><h2>${h(date.format(lesson.startedAt.toLocal()))}</h2>',
    );
    if (range.isNotEmpty) {
      output.write('<p>${h(rangeReference(l, range.first, range.last))}</p>');
    }
    for (final words in verses.values) {
      output.write(
        '<p class="ayah" lang="ar" dir="rtl">${words.join(' ')}</p>',
      );
    }
    if (marks.isNotEmpty) {
      output.write('<h3>${h(l.markHistory)}</h3><ul>');
      final shown = <String>{};
      for (final mark in marks) {
        if (!shown.add('${mark.annotationId}:${mark.wordId}')) continue;
        final label =
            '${verseReference(l, mark.wordId)} · ${mistakeLabel(l, mark.type)}';
        output.write(
          '<li>${h(label)}${mark.note == null ? '' : ' · ${h(mark.note!)}'}</li>',
        );
      }
      output.write('</ul>');
    }
    output.write('</article>');
  }
  if (!hasLessons) output.write('<p>${h(l.noHistory)}</p>');
  final license = await rootBundle.loadString(
    'assets/quran/licenses/DigitalKhatt-text-MIT.txt',
  );
  output.write('''<footer><details><summary>Quran text licence</summary>
<p>DigitalKhatt Indo-Pak text. Lesson highlights added by Ta’allam.</p>
<pre>${h(license)}</pre></details></footer></html>''');
  return Uint8List.fromList(utf8.encode(output.toString()));
}
