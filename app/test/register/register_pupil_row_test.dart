import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/register/register_pupil_row.dart';

void main() {
  testWidgets(
    'register identifies the pupil, opens the record and submits one attendance change',
    (t) async {
      final student = Student.fromJson({
        'id': 'fixture',
        'full_name': 'Fictional Learner',
        'track': 'reading',
        'mushaf_layout': 'madani15',
        'created_at': '2026-11-27',
        'picture': 'car',
      });
      bool opened = false;
      Attendance? saved;
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: SizedBox(
              width: 280,
              child: RegisterPupilRow(
                pupil: student,
                detail: '09:15',
                attendance: Attendance.late,
                onProfile: () => opened = true,
                onAttendance: (v) => saved = v,
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text(student.fullName));
      expect(opened, isTrue);
      await t.tap(find.byType(DropdownButton<Attendance>));
      await t.pumpAndSettle();
      await t.tap(find.text('Absent').last);
      await t.pumpAndSettle();
      expect(saved, Attendance.absent);
      expect(t.takeException(), isNull);
    },
  );
}
