import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/auth/student_home.dart';
import 'package:madrasa_platform/core/theme.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/quran/recap.dart';
import 'package:madrasa_platform/quran/quran_page.dart';

Widget host(Widget body) => MaterialApp(
  theme: madrasaTheme(Brightness.dark),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: body),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await QuranData.load();
    await QuranData.page(1);
  });
  testWidgets(
    'recap expands marked words into complete printed lines and steps between them',
    (t) async {
      const marks = {'1:1:1': 1, '1:1:2': 3, '1:7:1': 1};
      final page = await QuranData.page(1);
      final lines = await buildRecapLines(marks, {
        '1:1:2',
      }, MushafLayout.madani15);
      expect(lines.length, greaterThan(1));
      final first = lines.first;
      expect(
        first.words.map((w) => w.id),
        page.words.where((w) => w.line == first.number).map((w) => w.id),
      );
      expect(first.marks['1:1:2'], 3);
      expect(first.repeated, {'1:1:2'});
      await t.pumpWidget(host(PupilRecap(load: () async => lines)));
      await t.pumpAndSettle();
      expect(find.text('Line 1 of ${lines.length}'), findsOneWidget);
      expect(find.text('Listen to 1:1 on Quran.com'), findsOneWidget);
      final repeated = find.byWidgetPredicate(
        (w) => w is QuranWordOverlay && w.style == WordHighlight.repeated,
      );
      expect(repeated, findsOneWidget);
      await t.tap(find.text('Next line'));
      await t.pumpAndSettle();
      expect(t.widget<RecapLineArt>(find.byType(RecapLineArt)).line, lines[1]);
      await t.tap(find.text('Previous line'));
      await t.pumpAndSettle();
      expect(t.widget<RecapLineArt>(find.byType(RecapLineArt)).line, first);
    },
  );
  test(
    'IndoPak recap uses its own printed line and deduplicates overlapping marks',
    () async {
      final lines = await buildRecapLines(
        {'1:1:1': 2, '1:1:2': 1},
        {'1:1:1'},
        MushafLayout.indopak15,
      );
      expect(lines.first.page.layout, MushafLayout.indopak15);
      expect(
        lines.first.words,
        lines.first.page.words
            .where((w) => w.line == lines.first.number)
            .toList(),
      );
      expect(lines.first.marks['1:1:1'], 2);
    },
  );
  testWidgets(
    'task shows its licensed chapter and actual ayahs; self report can only be saved once',
    (tester) async {
      final task = StudentTask.fromJson({
        'id': 'task',
        'student_id': 'child',
        'kind': 'reading',
        'from_word': '1:4:1',
        'to_word': '1:7:3',
        'set_by': 'tutor',
        'status': 'set',
        'created_at': '2026-11-27T12:00:00Z',
      });
      var completed = false, reads = 0, saves = 0;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => StudentTaskCard(
              task: task,
              completed: completed,
              onRead: () => reads++,
              onDone: () => setState(() {
                saves++;
                completed = true;
              }),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(QuranData.surahs.first.name), findsOneWidget);
      expect(find.text('Ayahs 4–7'), findsOneWidget);
      await tester.tap(find.text('Read'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect((reads, saves), (1, 1));
      expect(find.text('Marked as read'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Marked as read'),
            )
            .onPressed,
        isNull,
      );
    },
  );
}
