import 'package:flutter/widgets.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../profile/profile_labels.dart';
import '../quran/references.dart';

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

  /// English is written as a few plain sentences. Urdu and Arabic keep their
  /// fixed fact lines and still need a fluent teacher's review before
  /// approval. Every version is built from rules over the recorded facts.
  UpdateText render(String language, {DateTime? now}) =>
      language == 'en' ? _english(now ?? DateTime.now()) : _fixed(language);

  UpdateText _english(DateTime now) {
    final l = lookupAppLocalizations(const Locale('en'));
    final started = lesson.startedAt.toLocal(), clock = now.toLocal();
    final today =
        started.year == clock.year &&
        started.month == clock.month &&
        started.day == clock.day;
    final day = dayIn('en', lesson.startedAt);
    final when = today ? l.updateToday : l.updateOnDay(day);
    final from = lesson.fromWord, to = lesson.toWord;
    final passage = from != null && to != null
        ? rangeReference(l, from, to)
        : null;
    final full = <String>[], simple = <String>[];
    final absent = lesson.attendance == Attendance.absent;
    switch (lesson.attendance) {
      case Attendance.absent:
        full.add(l.updateAbsent(student, when));
        simple.add(l.updateSimpleAbsent(student));
      case Attendance.late:
        full.add(
          passage == null
              ? l.updateLate(student, when)
              : l.updateLateRead(student, when, passage),
        );
        simple.add(l.updateSimpleLate(student));
      case Attendance.present || null:
        full.add(
          passage == null
              ? l.updateCame(student, when)
              : l.updateRead(student, passage, when),
        );
        simple.add(
          today
              ? l.updateSimpleCame(student)
              : l.updateSimpleCameOn(student, day),
        );
    }
    if (!absent && passage != null) simple.add(l.updateSimpleRead(passage));
    if (!absent || mistakes.isNotEmpty) {
      final focus = _mostFrequent().map((t) => l.updateFocus(t.name)).toList();
      full.add(
        mistakes.isEmpty
            ? l.updateNoMistakes
            : l.updateMistakes(
                mistakes.length,
                focus.length == 1
                    ? focus.single
                    : l.updateAnd(
                        focus.sublist(0, focus.length - 1).join(', '),
                        focus.last,
                      ),
              ),
      );
      simple.add(l.updateSimpleMistakes(mistakes.length));
    }
    for (final task in homework) {
      final kind = taskKindLabel(l, task.kind).toLowerCase();
      final next = rangeReference(l, task.fromWord, task.toWord);
      final due = task.dueDate == null ? null : dayIn('en', task.dueDate!);
      full.add(
        due == null
            ? l.updateNext(kind, next)
            : l.updateNextBy(kind, next, due),
      );
      simple.add(l.updateSimpleNext(next));
      if (due != null) simple.add(l.updateSimpleBy(due));
    }
    return (body: full.join(' '), simple: simple.join('\n'));
  }

  /// The most frequent mistake types, in the fixed type order.
  List<MistakeType> _mostFrequent() {
    if (mistakes.isEmpty) return const [];
    final counts = <MistakeType, int>{};
    for (final type in mistakes) {
      counts.update(type, (count) => count + 1, ifAbsent: () => 1);
    }
    final most = counts.values.reduce((a, b) => a > b ? a : b);
    return MistakeType.values.where((type) => counts[type] == most).toList();
  }

  UpdateText _fixed(String language) {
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
      full.add(l.familyRange(rangeReference(l, from, to)));
    }
    full.add(l.familyMistakes(mistakes.length));
    simple.add(l.familySimpleMarks(mistakes.length));
    if (mistakes.isNotEmpty) {
      final types = _mostFrequent().map((type) => mistakeLabel(l, type));
      full.add(l.familyCommon(types.join(' / ')));
    }
    for (final task in homework) {
      final passage = rangeReference(l, task.fromWord, task.toWord);
      full.add(l.familyHomework('${taskKindLabel(l, task.kind)} · $passage'));
      simple.add(l.familySimpleTask(passage));
      if (task.dueDate case final DateTime due) {
        final date = l.familyWhen(dayIn(language, due));
        full.add(date);
        simple.add(date);
      }
    }
    return (body: full.join(' '), simple: simple.join('\n'));
  }
}
