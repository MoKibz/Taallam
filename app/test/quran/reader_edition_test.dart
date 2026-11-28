import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/quran/quran_page.dart';
import 'package:madrasa_platform/quran/reader_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await QuranData.load();
    for (final page in [602, 603, 604]) {
      await QuranData.page(page);
    }
    for (final page in [608, 609, 610]) {
      await QuranData.page(page, MushafLayout.indopak15);
    }
  });
  const last = '114:6:3';
  Widget reader(Future<void> Function(MushafLayout) save) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: ReaderScreen(
      page: 604,
      wordId: last,
      title: 'Mark history',
      showPagePicker: true,
      initialVerse: '114:6',
      highlights: const {last: WordHighlight.repeated},
      onLayoutChanged: save,
    ),
  );
  Future<void> renderUntil(WidgetTester tester, Finder target) async {
    for (var frame = 0; frame < 25; frame++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 12)),
      );
      await tester.pump(const Duration(milliseconds: 40));
      if (target.evaluate().isNotEmpty) return;
    }
    expect(
      target,
      findsWidgets,
      reason: 'Expected the reader to render the requested page',
    );
  }

  Future<void> switchEdition(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Madani · 15 lines'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 360));
    await tester.tap(find.text('IndoPak · 15 lines'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 360));
    await tester.pump();
    await tester.pump();
  }

  testWidgets(
    'switching edition preserves canonical marks, range and context',
    (tester) async {
      MushafLayout? saved;
      await tester.pumpWidget(reader((value) async => saved = value));
      await renderUntil(tester, find.byTooltip('Madani · 15 lines'));
      await switchEdition(tester);
      await renderUntil(
        tester,
        find.byKey(const ValueKey('quran-word-114:6:3')),
      );
      expect(saved, MushafLayout.indopak15);
      final number = QuranData.pageOf(last, saved!);
      final page = tester.widget<QuranPage>(find.byKey(ValueKey(number)));
      expect(page.layout, saved);
      expect(page.highlights[last], WordHighlight.repeated);
      expect(find.text('Mark history'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Page $number'), findsOneWidget);
      expect(find.byKey(const ValueKey('quran-word-114:6:3')), findsOneWidget);
    },
  );

  testWidgets('a practice range keeps both endpoints across page turns', (
    tester,
  ) async {
    final from = (await QuranData.page(603)).words.last.id;
    final to = (await QuranData.page(604)).words.first.id;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ReaderScreen(
          page: 603,
          wordId: from,
          title: 'Practice range',
          highlights: {from: WordHighlight.start, to: WordHighlight.end},
        ),
      ),
    );
    await renderUntil(tester, find.byKey(ValueKey('quran-word-$from')));
    final startPage = tester.widget<QuranPage>(find.byKey(const ValueKey(603)));
    expect(startPage.highlights[from], WordHighlight.start);
    final next = AppLocalizations.of(
      tester.element(find.byType(ReaderScreen)),
    )!.quranNextPage;
    await tester.tap(find.byTooltip(next));
    await renderUntil(tester, find.text('Page 604'));
    await renderUntil(tester, find.byKey(ValueKey('quran-word-$to')));
    final endPage = tester.widget<QuranPage>(find.byKey(const ValueKey(604)));
    expect(endPage.highlights[to], WordHighlight.end);
    expect(find.text('Practice range'), findsOneWidget);
  });

  testWidgets(
    'a failed preference save leaves the current printed page available',
    (tester) async {
      await tester.pumpWidget(reader((_) async => throw StateError('offline')));
      await renderUntil(tester, find.byTooltip('Madani · 15 lines'));
      await switchEdition(tester);
      expect(find.byTooltip('Madani · 15 lines'), findsOneWidget);
      expect(find.byKey(const ValueKey('quran-word-114:6:3')), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Page 604'), findsOneWidget);
    },
  );
}
