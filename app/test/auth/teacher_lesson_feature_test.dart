import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/auth/teacher_workspace_feature.dart';
import 'package:madrasa_platform/core/theme.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/models/models.dart';

void main() {
  testWidgets(
    'featured lesson wraps at phone width and returns to an active call',
    (tester) async {
      final pupil = Student.fromJson({
        'id': 'pupil',
        'full_name': 'Example Student',
        'track': 'reading',
        'mushaf_layout': 'madani15',
        'created_at': '2026-11-27',
      });
      var opened = false;
      var called = false;
      var inPerson = false;
      Future<void> pump(bool active) => tester.pumpWidget(
        MaterialApp(
          theme: madrasaTheme(Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(
                  width: 298,
                  child: TeacherLessonFeature(
                    pupil: pupil,
                    task: 'Reading',
                    active: active,
                    appointment: 'Today · 11:00',
                    onPupil: () => opened = true,
                    onCall: () => called = true,
                    onInPerson: () => inPerson = true,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await pump(false);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(pupil.fullName));
      expect(opened, isTrue);
      await tester.ensureVisible(find.text('Call'));
      await tester.tap(find.text('Call'));
      expect(called, isTrue);
      await tester.ensureVisible(find.text('In person'));
      await tester.tap(find.text('In person'));
      expect(inPerson, isTrue);
      await pump(true);
      expect(find.text('In person'), findsNothing);
      expect(find.text('Call'), findsNothing);
      expect(find.text('Lesson in progress'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
