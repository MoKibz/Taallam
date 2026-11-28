import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/auth/student_home.dart';
import 'package:madrasa_platform/core/theme.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/quran/printed_art.dart';
import 'package:madrasa_platform/quran/quran_page.dart';
import 'package:madrasa_platform/quran/reader_screen.dart';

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
    'practice tiles use page crops, open their word and wake reader controls',
    (tester) async {
      tester.view.physicalSize = const Size(375, 750);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const ids = ['1:1:1', '1:2:1', '1:3:1', '1:4:1'];
      await tester.pumpWidget(
        host(const PracticeWords(words: ids, layout: MushafLayout.madani15)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PrintedWord), findsNWidgets(3));
      final crops = tester
          .widgetList<PrintedWord>(find.byType(PrintedWord))
          .toList();
      expect(crops.map((c) => c.word.id), ids.take(3));
      expect(crops.every((c) => c.page.number == 1), isTrue);
      // Screen readers hear the ayah, never the stored word ID.
      expect(
        find.bySemanticsLabel(RegExp(r', Al-Fatihah, ayah 2$')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp(r'\d+:\d+:\d+')), findsNothing);
      await tester.tap(find.byType(PrintedWord).at(1));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ReaderScreen>(find.byType(ReaderScreen)).wordId,
        ids[1],
      );
      expect(
        tester
            .widget<QuranPage>(find.byType(QuranPage).first)
            .highlights[ids[1]],
        WordHighlight.start,
      );
      await tester.pump(MadrasaMotion.chromeTimeout);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Go to surah').hitTestable(), findsNothing);
      await tester.tapAt(
        tester.getCenter(find.byKey(ValueKey('quran-word-${ids[1]}'))),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Go to surah').hitTestable(), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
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
