import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/quran/quran_page.dart';
import 'package:madrasa_platform/quran/reader_screen.dart';

Widget host(Widget body) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: body),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await QuranData.load();
    for (final number in QuranData.availablePages) {
      await QuranData.page(number);
    }
  });

  test(
    'edition keys preserve reading order, ranges and verse references',
    () async {
      expect(
        QuranData.availablePages,
        containsAll([1, for (var p = 582; p <= 604; p++) p]),
      );
      expect(QuranData.wordsInRange('1:1:4', '1:2:2'), [
        '1:1:4',
        '1:2:1',
        '1:2:2',
      ]);
      expect(QuranData.wordsInRange('1:2:1', '1:1:1'), isEmpty);
      expect(QuranData.wordsInRange('1:1:3', '1:1:2'), isEmpty);
      expect(QuranData.pageOf('90:1:01', MushafLayout.madani15), 0);
      final ids = <String>{};
      for (final number in QuranData.availablePages) {
        final page = await QuranData.page(number);
        for (final word in page.words) {
          expect(ids.add(word.id), isTrue);
          expect(QuranData.pageOf(word.id, MushafLayout.madani15), number);
          expect(QuranData.translationForVerse(word.verse), isNotEmpty);
          expect(word.text, isNotEmpty);
          expect(word.box.isEmpty, isFalse);
        }
      }
      expect(ids.length, QuranData.availablePages.length == 604 ? 77432 : 2337);
      expect(QuranData.wordsInRange('1:1:1', '114:6:3').length, 77432);
    },
  );

  testWidgets(
    'source word centres invoke the corresponding teacher action on every installed page',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 750);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? last;
      for (final pageNumber in QuranData.availablePages) {
        final page = await QuranData.page(pageNumber);
        await tester.pumpWidget(
          host(
            QuranPage(
              page: pageNumber,
              layout: MushafLayout.madani15,
              onWordTap: (word) => last = word,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final display = tester.getRect(find.byType(Image));
        final factor = display.width / page.size.width;
        for (final word in page.words) {
          last = null;
          await tester.tapAt(display.topLeft + word.box.center * factor);
          expect(last, word.id, reason: 'Printed ink centre for ${word.id}');
        }
      }
    },
  );

  testWidgets(
    'adult repeat emphasis keeps a clay outline without covering printed ink',
    (tester) async {
      await tester.pumpWidget(
        host(
          const QuranPage(
            page: 1,
            layout: MushafLayout.madani15,
            highlights: {
              '1:1:1': WordHighlight.mistake,
              '1:1:2': WordHighlight.repeated,
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      BoxDecoration decoration(String id, WordHighlight style) {
        final hit = find.descendant(
          of: find.byKey(ValueKey<(String, WordHighlight?)>((id, style))),
          matching: find.byType(DecoratedBox),
        );
        return tester.widget<DecoratedBox>(hit).decoration as BoxDecoration;
      }

      final mark = decoration('1:1:1', WordHighlight.mistake);
      final repeat = decoration('1:1:2', WordHighlight.repeated);
      final normalLine = (mark.border! as Border).top;
      final repeatLine = (repeat.border! as Border).top;
      expect(repeatLine.width, greaterThan(normalLine.width));
      expect(repeatLine.color, normalLine.color);
      expect(mark.color, isNull);
      expect(repeat.color, isNull);
    },
  );

  testWidgets('text hidden removes artwork, callbacks, and word semantics', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const QuranPage(page: 1, layout: MushafLayout.madani15, hidden: true),
      ),
    );
    expect(find.byType(Image), findsNothing);
    expect(find.byKey(const ValueKey('quran-word-1:1:1')), findsNothing);
    expect(find.text('Text hidden'), findsOneWidget);
  });

  testWidgets(
    'reader opens word details, English verses and next installed page',
    (tester) async {
      await tester.pumpWidget(host(const ReaderScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('quran-word-1:1:1')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.textContaining('unavailable in this edition'),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('English verse translation'));
      await tester.pumpAndSettle();
      expect(find.text(QuranData.translationOf(1, 1)), findsOneWidget);
      await tester.tap(find.text('Verse 1:1'));
      await tester.pumpAndSettle();
      final selectedPage = tester.widget<QuranPage>(
        find.byType(QuranPage).first,
      );
      expect(selectedPage.highlightedVerse, '1:1');
      await tester.tap(find.byTooltip('Next page'));
      await tester.pumpAndSettle();
      expect(find.text('Page ${QuranData.availablePages[1]}'), findsOneWidget);
      await tester.tap(find.byTooltip('Enlarge page'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Fit page'), findsOneWidget);
    },
  );
  testWidgets('swipe a printed page and jump to a selected surah', (
    tester,
  ) async {
    await tester.pumpWidget(host(const ReaderScreen(page: 604)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('quran-word-114:6:3')), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-500, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Page 603'), findsOneWidget);
    await tester.tap(find.byTooltip('Go to surah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1. ${QuranData.surahs.first.name}'));
    await tester.pumpAndSettle();
    expect(find.text('Page 1'), findsOneWidget);
  });
}
