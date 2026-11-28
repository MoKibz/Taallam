import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';

String attendanceLabel(AppLocalizations l, Attendance? value) =>
    switch (value) {
      Attendance.present => l.present,
      Attendance.late => l.late,
      Attendance.absent => l.absent,
      null => l.unknownAttendance,
    };

String mistakeLabel(AppLocalizations l, MistakeType value) => switch (value) {
  MistakeType.tajweed => l.tajweed,
  MistakeType.pronunciation => l.pronunciation,
  MistakeType.forgot => l.forgot,
  MistakeType.wrongWord => l.wrongWord,
  MistakeType.stop => l.stopMistake,
};

String taskKindLabel(AppLocalizations l, TaskKind value) => switch (value) {
  TaskKind.reading => l.reading,
  TaskKind.sabak => l.sabak,
  TaskKind.sabqi => l.sabqi,
  TaskKind.manzil => l.manzil,
};

String noteLabel(AppLocalizations l, NoteKind kind) => switch (kind) {
  NoteKind.strength => l.strength,
  NoteKind.weakness => l.weakness,
  NoteKind.general => l.general,
};

String _intlLocale(BuildContext context) =>
    Intl.canonicalizedLocale(Localizations.localeOf(context).toString());

/// Weekday, day and short month, e.g. "Sat 28 Nov" in English. Other
/// languages use their own order and names for the same fields.
String localDay(BuildContext context, DateTime value) =>
    dayIn(_intlLocale(context), value);

/// [localDay] for a language code chosen outside the widget tree, such as
/// the language of a parent update.
String dayIn(String locale, DateTime value) {
  final format = locale.startsWith('en')
      ? DateFormat('EEE d MMM', locale)
      : DateFormat.MMMEd(locale);
  return format.format(value.toLocal());
}

/// 24-hour clock time, e.g. "17:30".
String localTime(BuildContext context, DateTime value) =>
    DateFormat.Hm(_intlLocale(context)).format(value.toLocal());

/// Day and time together, e.g. "Sat 28 Nov · 17:30".
String localDayTime(BuildContext context, DateTime value) =>
    '${localDay(context, value)} · ${localTime(context, value)}';
