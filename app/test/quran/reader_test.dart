import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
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

  testWidgets('enlarged live ink sends the touched word ID to the teacher', (
    tester,
  ) async {
    String? last;
    Widget live(bool enlarged) => host(
      QuranPage(
        page: 1,
        layout: MushafLayout.madani15,
        enlarged: enlarged,
        onWordTap: (id) => last = id,
      ),
    );
    await tester.pumpWidget(live(false));
    await tester.pumpAndSettle();
    await tester.pumpWidget(live(true));
    await tester.pumpAndSettle();
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    expect(viewer.transformationController!.value.getMaxScaleOnAxis(), 2);
    final printed = tester.getRect(find.byType(Image));
    final page = await QuranData.page(1);
    final viewport = tester.getRect(find.byType(InteractiveViewer));
    final word = page.words.firstWhere(
      (word) => viewport.contains(
        printed.topLeft + word.box.center * (printed.width / page.size.width),
      ),
    );
    await tester.tapAt(
      printed.topLeft + word.box.center * (printed.width / page.size.width),
    );
    expect(last, word.id);
    expect(find.byTooltip('Close'), findsNothing);
  });
  testWidgets(
    'ordinary and repeated corrections have independent marker layers',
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
      final overlays = tester.widgetList<QuranWordOverlay>(
        find.byType(QuranWordOverlay),
      );
      expect(overlays.any((w) => w.style == WordHighlight.mistake), isTrue);
      expect(overlays.any((w) => w.style == WordHighlight.repeated), isTrue);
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
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.textContaining('unavailable in this edition'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Close'));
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
  testWidgets(
    'pinch enlarges printed art and one finger pans without changing page',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(host(const ReaderScreen()));
      await tester.pumpAndSettle();
      final reader = find.byKey(const ValueKey('continuous-quran-scroll'));
      final center = tester.getCenter(reader);
      final ink = find.descendant(
        of: find.byKey(const ValueKey(1)),
        matching: find.byType(Image),
      );
      final beforeZoom = tester.getRect(ink);
      final left = await tester.startGesture(center - const Offset(35, 0));
      final right = await tester.startGesture(center + const Offset(35, 0));
      for (final dx in [55.0, 75.0, 105.0]) {
        await left.moveTo(center - Offset(dx, 0));
        await right.moveTo(center + Offset(dx, 0));
        await tester.pump();
      }
      await left.up();
      await right.up();
      await tester.pumpAndSettle();
      final zoomed = tester.getRect(ink);
      expect(zoomed.width / beforeZoom.width, greaterThan(1.4));
      expect(
        zoomed.size.aspectRatio,
        closeTo(beforeZoom.size.aspectRatio, .0001),
      );
      await tester.drag(reader, const Offset(80, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(ink).left, greaterThan(zoomed.left));
      expect(find.text('Page 1'), findsOneWidget);
      await tester.tap(find.byTooltip('Fit page'));
      await tester.pumpAndSettle();
      expect(tester.getSize(ink).width, closeTo(beforeZoom.width, .01));

      final originalWidth = tester.getSize(find.byType(Image).first).width;
      await tester.tap(find.byTooltip('English verse translation'));
      await tester.pumpAndSettle();
      final text = tester.widget<Text>(
        find.text(QuranData.translationOf(1, 1)),
      );
      expect(text.style!.fontSize, greaterThanOrEqualTo(18));
      expect(
        tester.getSize(find.byType(Image).first).width,
        greaterThanOrEqualTo(originalWidth),
      );
    },
  );

  testWidgets(
    'vertical wheel scrolls between printed pages; a horizontal trackpad swipe turns exactly once',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1140, 820);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host(const ReaderScreen()));
      await tester.pumpAndSettle();
      final reader = find.byKey(const ValueKey('continuous-quran-scroll'));
      final where = tester.getCenter(reader);
      await tester.sendEventToBinding(
        PointerScrollEvent(position: where, scrollDelta: const Offset(0, 390)),
      );
      await tester.pumpAndSettle();
      final pages = tester.widgetList<QuranPage>(find.byType(QuranPage));
      expect(pages.map((p) => p.page), containsAll([1, 2]));
      expect(tester.getTopLeft(find.byKey(const ValueKey(1))).dy, lessThan(0));
      await tester.sendEventToBinding(
        PointerScrollEvent(position: where, scrollDelta: const Offset(0, 420)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Page 2'), findsOneWidget);
      final pad = await tester.createGesture(kind: PointerDeviceKind.trackpad);
      await pad.panZoomStart(where);
      await pad.panZoomUpdate(where, pan: const Offset(90, 2));
      await pad.panZoomEnd();
      await tester.pumpAndSettle();
      expect(find.text('Page 3'), findsOneWidget);
      await pad.panZoomStart(where);
      await pad.panZoomUpdate(where, pan: const Offset(4, -735));
      await pad.panZoomEnd();
      await tester.pumpAndSettle();
      expect(find.text('Page 4'), findsOneWidget);
      await pad.panZoomStart(where);
      await pad.panZoomUpdate(where, pan: const Offset(2, 735));
      await pad.panZoomEnd();
      await tester.pumpAndSettle();
      expect(find.text('Page 3'), findsOneWidget);
    },
  );

  testWidgets('swipe a printed page and jump to a selected surah', (
    tester,
  ) async {
    await tester.pumpWidget(host(const ReaderScreen(page: 604)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('quran-word-114:6:3')), findsOneWidget);
    await tester.fling(
      find.byKey(const ValueKey('continuous-quran-scroll')),
      const Offset(-500, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Page 603'), findsOneWidget);
    await tester.tap(find.byTooltip('Go to surah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1. ${QuranData.surahs.first.name}'));
    await tester.pumpAndSettle();
    expect(find.text('Page 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Go to surah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '١١٤');
    await tester.pumpAndSettle();
    await tester.tap(find.text('114. ${QuranData.surahs.last.name}'));
    await tester.pumpAndSettle();
    expect(find.text('Page 604'), findsOneWidget);
  });
}
