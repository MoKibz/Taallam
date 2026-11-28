import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/core/avatars.dart';
import 'package:madrasa_platform/core/theme.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/models/models.dart';

void main() {
  testWidgets(
    'a pupil can preview all seven pictures and keep the current one',
    (tester) async {
      final pupil = Student.fromJson({
        'id': 'demo',
        'full_name': 'Example Pupil',
        'track': 'reading',
        'mushaf_layout': 'madani15',
        'picture': 'rocket',
        'created_at': '2026-11-27',
      });
      bool? changed;
      await tester.pumpWidget(
        MaterialApp(
          theme: madrasaTheme(Brightness.dark),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => Scaffold(
              body: IconButton(
                onPressed: () async =>
                    changed = await choosePupilPicture(context, pupil),
                icon: PupilAvatar(student: pupil),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      for (final name in [
        'Car',
        'Rocket',
        'Kite',
        'Boat',
        'Ball',
        'Plane',
        'Bike',
      ]) {
        expect(find.text(name), findsOneWidget);
      }
      await tester.tap(find.text('Rocket'));
      await tester.pumpAndSettle();
      expect(changed, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
