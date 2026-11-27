import 'package:flutter/widgets.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../profile/profile_labels.dart';
import '../quran/quran_data.dart';

typedef UpdateText = ({String body, String simple});

String languageName(AppLocalizations l, String code) => switch (code) {
  'ur' => l.familyUrdu,
  'ar' => l.familyArabic,
  'en' => l.familyEnglish,
  _ => code,
};

TextDirection messageDirection(String language) =>
    {'ur', 'ar'}.contains(language) ? TextDirection.rtl : TextDirection.ltr;

/// Render only lesson facts. Chapter names come from the licensed edition.
class UpdateFacts {
  const UpdateFacts({
    required this.student,
    required this.lesson,
    required this.mistakes,
    required this.homework,
  });
  final String student;
  final LessonSession lesson;
  final List<MistakeType> mistakes;
  final List<StudentTask> homework;

  UpdateText render(String language) {
    final l = lookupAppLocalizations(Locale(language));
    final full = [l.familyHeading(student)];
    final simple = <String>[student];
    final attendance = switch (lesson.attendance) {
      Attendance.present => l.familyPresent,
      Attendance.absent => l.familyAbsent,
      Attendance.late => l.familyLate,
      null => null,
    };
    if (attendance != null) {
      full.add(attendance);
      simple.add(attendance);
    }
    final from = lesson.fromWord;
    final to = lesson.toWord;
    if (from != null && to != null) {
      full.add(l.familyRange(_range(l, from, to)));
    }
    full.add(l.familyMistakes(mistakes.length));
    simple.add(l.familySimpleMarks(mistakes.length));
    if (mistakes.isNotEmpty) {
      final counts = <MistakeType, int>{};
      for (final type in mistakes) {
        counts.update(type, (count) => count + 1, ifAbsent: () => 1);
      }
      final most = counts.values.reduce((a, b) => a > b ? a : b);
      final types = MistakeType.values
          .where((type) => counts[type] == most)
          .map((type) => mistakeLabel(l, type));
      full.add(l.familyCommon(types.join(' / ')));
    }
    for (final task in homework) {
      final passage = _range(l, task.fromWord, task.toWord);
      final exact = l.familyExactRange(passage, task.fromWord, task.toWord);
      full.add(l.familyHomework('${taskKindLabel(l, task.kind)} · $exact'));
      simple.add(l.familySimpleTask(passage));
      if (task.dueDate case final DateTime due) {
        final date = l.familyWhen(due.toIso8601String().split('T').first);
        full.add(date);
        simple.add(date);
      }
    }
    return (body: full.join(' '), simple: simple.join('\n'));
  }

  String _range(AppLocalizations l, String from, String to) {
    final first = from.split(':');
    final last = to.split(':');
    if (first.length != 3 || last.length != 3) return '$from–$to';
    String chapter(String id) {
      final number = int.parse(id);
      return QuranData.surahs
              .where((s) => s.number == number)
              .firstOrNull
              ?.name ??
          l.familySurah(number);
    }

    final start = l.familyVerse(chapter(first[0]), first[1]);
    if (first[0] != last[0]) {
      return l.familyPassages(start, l.familyVerse(chapter(last[0]), last[1]));
    }
    return first[1] == last[1]
        ? start
        : l.familyVerses(chapter(first[0]), first[1], last[1]);
  }
}
