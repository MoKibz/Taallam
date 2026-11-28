import 'dart:async';
import 'package:madrasa_platform/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/lesson/wrap_up_sheet.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/quran/quran_page.dart';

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
                  await showModalBottomSheet<bool>(
                    context: c,
                    isScrollControlled: true,
                    builder: (_) => WrapUpSheet(
                      onSubmit: (wrap) async => result.value = wrap,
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
      for (final (kind, first, last) in [
        ('sabqi', '113:1:1', '113:3:4'),
        ('manzil', '1:1:1', '1:3:2'),
      ]) {
        final choose = find.byKey(ValueKey('pick-$kind'));
        await tester.ensureVisible(choose);
        await tester.tap(choose);
        await tester.pumpAndSettle();
        tester.widget<QuranPage>(find.byType(QuranPage)).onWordTap!(first);
        await tester.pump();
        tester.widget<QuranPage>(find.byType(QuranPage)).onWordTap!(last);
        await tester.pump();
        await tester.tap(find.text('Use this passage'));
        await tester.pumpAndSettle();
      }
      final finish = find.byKey(const ValueKey('wrap-end-for-everyone'));
      await tester.ensureVisible(finish);
      await tester.tap(finish);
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

  testWidgets(
    'cancel is available until submission; failure keeps input and retry ends once',
    (t) async {
      final committed = Completer<void>();
      final attempts = <Map<String, dynamic>>[];
      final results = <bool?>[];
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () async {
                  final ended = await showMadrasaSheet<bool>(
                    context: context,
                    showDragHandle: false,
                    dismissOnOutsideOrDrag: false,
                    builder: (_) => WrapUpSheet(
                      tasks: [
                        StudentTask.fromJson({
                          'id': 'open-task',
                          'student_id': 'pupil',
                          'kind': 'reading',
                          'from_word': '1:1:1',
                          'to_word': '1:1:2',
                          'status': 'set',
                          'set_by': 'teacher',
                          'created_at': '2026-11-27',
                        }),
                      ],
                      first: null,
                      last: null,
                      hifz: false,
                      onSubmit: (wrap) async {
                        attempts.add(wrap);
                        if (attempts.length == 1) {
                          throw StateError('Save rejected');
                        }
                        await committed.future;
                      },
                    ),
                  );
                  results.add(ended);
                },
                child: const Text('Finish'),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(Finder finder) async {
        await t.ensureVisible(finder);
        await t.tap(finder);
        await t.pumpAndSettle();
      }

      await tap(find.text('Finish'));
      await tap(find.text('Cancel'));
      expect(results, [null]);
      expect(attempts, isEmpty);
      await tap(find.text('Finish'));
      await t.enterText(
        find.byKey(const ValueKey('wrap-private-note')),
        'Fictional lesson note',
      );
      await t.enterText(
        find.byKey(const ValueKey('wrap-homework')),
        'Practise together',
      );
      final button = find.byKey(const ValueKey('wrap-end-for-everyone'));
      expect(find.text('End lesson for everyone'), findsOneWidget);
      await tap(button);
      expect(
        find.textContaining('Your entries are still here'),
        findsOneWidget,
      );
      expect(find.text('Fictional lesson note'), findsOneWidget);
      final submit = t.widget<FilledButton>(button).onPressed!;
      submit();
      submit();
      await t.pumpAndSettle();
      expect(attempts.length, 2);
      expect(attempts[0], attempts[1]);
      expect(attempts.last['grades'], isEmpty);
      expect(attempts.last['note'], 'Fictional lesson note');
      expect(attempts.last['homework_instruction'], 'Practise together');
      expect(t.widget<FilledButton>(button).onPressed, isNull);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(WrapUpSheet), findsOneWidget);
      committed.complete();
      await t.pumpAndSettle();
      expect(results, [null, true]);
      expect(find.byType(WrapUpSheet), findsNothing);
      expect(find.text('Finish'), findsOneWidget);
    },
  );
}
