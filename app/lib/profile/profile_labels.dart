import 'package:flutter/material.dart';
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

String localDay(BuildContext context, DateTime value) =>
    MaterialLocalizations.of(context).formatMediumDate(value.toLocal());
