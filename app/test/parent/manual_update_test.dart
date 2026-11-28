import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/parent/manual_parent_update.dart';

void main() {
  testWidgets(
    'manual update saves privately or sends only after its recipient preview is approved',
    (t) async {
      final pupil = Student.fromJson({
        'id': 'fixture',
        'full_name': 'Fictional Learner',
        'track': 'reading',
        'mushaf_layout': 'madani15',
        'created_at': '2026-11-27',
      });
      final saved = <String>[], sent = <String>[];
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ManualParentUpdate(
                    pupils: [pupil],
                    guardianNamesByPupil: {
                      pupil.id: ['Samira Noor'],
                    },
                    save: (id, student, language, body) async => saved.add(id),
                    approve: (id, language, body) async => sent.add(id),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      Future<void> open() async {
        await t.tap(find.text('Open'));
        await t.pumpAndSettle();
        expect(testerText(t), isEmpty);
        expect(find.textContaining('Samira Noor'), findsOneWidget);
        await t.enterText(find.byType(TextField), 'Fictional lesson update.');
        await t.pumpAndSettle();
      }

      await open();
      await t.tap(find.text('Save draft'));
      await t.pumpAndSettle();
      expect(saved, hasLength(1));
      expect(sent, isEmpty);
      await open();
      await t.tap(find.text('Review and send'));
      await t.pumpAndSettle();
      expect(sent, isEmpty);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining('Samira Noor'),
        ),
        findsOneWidget,
      );
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(saved, hasLength(1));
      await t.tap(find.text('Review and send'));
      await t.pumpAndSettle();
      await t.tap(find.text('Approve and send'));
      await t.pumpAndSettle();
      expect(saved, hasLength(2));
      expect(sent, [saved.last]);
    },
  );
}

String testerText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;
