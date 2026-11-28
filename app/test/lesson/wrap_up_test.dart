import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/lesson/wrap_up_sheet.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/quran/quran_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(QuranData.load);
  testWidgets(
    'hifz teacher grades only the heard part and sets all three next ranges',
    (tester) async {
      final result = ValueNotifier<Map<String, dynamic>?>(null);
      final tasks = [
        for (final kind in ['sabak', 'sabqi', 'manzil'])
          StudentTask.fromJson({
            'id': kind,
            'student_id': 'pupil',
            'kind': kind,
            'from_word': '112:1:1',
            'to_word': '112:4:5',
            'status': 'set',
            'set_by': 'teacher',
            'created_at': '2026-11-27T00:00:00Z',
          }),
      ];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (c) => Scaffold(
              body: FilledButton(
                child: const Text('Open'),
                onPressed: () async {
                  result.value =
                      await showModalBottomSheet<Map<String, dynamic>>(
                        context: c,
                        isScrollControlled: true,
                        builder: (_) => WrapUpSheet(
                          tasks: tasks,
                          first: '112:1:1',
                          last: '112:4:5',
                          hifz: true,
                        ),
                      );
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Done').first);
      for (final label in ['Recent revision', 'Older revision']) {
        final chip = find.widgetWithText(FilterChip, label);
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pumpAndSettle();
      }
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(6));
      for (final (index, value) in [
        (2, '113:1:1'),
        (3, '113:3:4'),
        (4, '1:1:1'),
        (5, '1:3:2'),
      ]) {
        await tester.ensureVisible(fields.at(index));
        await tester.enterText(fields.at(index), value);
      }
      final finish = find.widgetWithText(FilledButton, 'Finish');
      await tester.ensureVisible(finish);
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(result.value, isNull);
      await tester.tap(find.text('Stay in lesson'));
      await tester.pumpAndSettle();
      await tester.tap(finish);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('call-confirm-exit')));
      await tester.pumpAndSettle();
      final wrap = result.value!;
      expect(wrap['grades'], [
        {'task_id': 'sabak', 'status': 'done'},
      ]);
      expect((wrap['next_tasks'] as List).map((item) => item['kind']), [
        'sabak',
        'sabqi',
        'manzil',
      ]);
      expect(wrap['next_tasks'][1]['from_word'], '113:1:1');
      expect(wrap['next_tasks'][2]['to_word'], '1:3:2');
    },
  );
}
