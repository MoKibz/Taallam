import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/quran/quran_page.dart';
import 'package:madrasa_platform/quran/reader_screen.dart';
import 'package:madrasa_platform/quran/reflow_quran_page.dart';

Widget host(Widget body, {String language = 'en'}) => MaterialApp(
  locale: Locale(language),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: body),
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await QuranData.load();
    for (final page in [1, 2, 3, 4]) {
      await QuranData.page(page);
    }
  });
  testWidgets(
    'zoom buttons enlarge in steps around a fixed anchor and fit restores margins',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(host(const ReaderScreen()));
      await t.pumpAndSettle();
      final ink = find.descendant(
        of: find.byKey(const ValueKey(1)),
        matching: find.byType(Image),
      );
      Rect area() => t.getRect(ink);
      final orig = area();
      expect(orig.left, greaterThan(0));
      expect(orig.right, lessThan(390));
      await t.tap(find.byTooltip('Enlarge page'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 60));
      expect(area().width, greaterThan(orig.width));
      expect(area().width, lessThan(orig.width * 1.25));
      await t.pumpAndSettle();
      expect(area().width, closeTo(orig.width * 1.25, .1));
      await t.tap(find.byTooltip('Enlarge page'));
      await t.pumpAndSettle();
      expect(area().width, closeTo(orig.width * 1.5, .1));
      expect(area().center.dx, closeTo(orig.center.dx, 1));
      await t.tap(find.byTooltip('Make smaller'));
      await t.pumpAndSettle();
      expect(area().width, closeTo(orig.width * 1.25, .1));
      await t.tap(find.byTooltip('Fit page'));
      await t.pumpAndSettle();
      expect(area(), orig);
    },
  );
  testWidgets(
    'physical right advances and left goes back in the Arabic interface',
    (t) async {
      await t.pumpWidget(host(const ReaderScreen(page: 2), language: 'ar'));
      await t.pumpAndSettle();
      final labels = AppLocalizations.of(t.element(find.byType(ReaderScreen)))!;
      final next = find.byTooltip(labels.quranNextPage),
          prev = find.byTooltip(labels.quranPreviousPage);
      expect(t.getCenter(next).dx, greaterThan(t.getCenter(prev).dx));
      await t.tap(next);
      await t.pumpAndSettle();
      expect(find.text(labels.quranPageLabel(3)), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pumpAndSettle();
      expect(find.text(labels.quranPageLabel(2)), findsOneWidget);
    },
  );
  testWidgets(
    'larger flowing words keep page margins, wrap RTL and retain canonical marks and actions',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      double scale = 1;
      String? tapped;
      await t.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, update) => Column(
              children: [
                TextButton(
                  onPressed: () => update(() => scale = 2),
                  child: const Text('enlarge'),
                ),
                Expanded(
                  child: ReflowQuranPage(
                    page: 1,
                    layout: MushafLayout.madani15,
                    fontScale: scale,
                    highlights: const {'1:1:1': WordHighlight.mistake},
                    onWordTap: (id) => tapped = id,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final page = await QuranData.page(1);
      Finder word(String id) => find.byKey(ValueKey('reflow-word-$id'));
      final first = word(page.words.first.id);
      final before = t.getRect(first);
      expect(
        t
            .widget<Text>(
              find.descendant(of: first, matching: find.byType(Text)),
            )
            .data,
        page.words.first.text,
      );
      await t.tap(first);
      expect(tapped, page.words.first.id);
      await t.tap(find.text('enlarge'));
      await t.pumpAndSettle();
      final ys = <int>{};
      for (final w in page.words) {
        final rect = t.getRect(word(w.id));
        expect(rect.left, greaterThanOrEqualTo(15.9));
        expect(rect.right, lessThanOrEqualTo(304.1));
        ys.add(rect.top.round());
      }
      expect(ys.length, greaterThan(2));
      expect(t.getSize(first).height, greaterThan(before.height));
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'flowing selection shares source word IDs and respects hidden lesson text',
    (t) async {
      List<String>? marked;
      Widget page({bool hidden = false}) => host(
        ReflowQuranPage(
          page: 1,
          layout: MushafLayout.madani15,
          hidden: hidden,
          onMarkSelection: (ids) => marked = ids,
        ),
      );
      await t.pumpWidget(page());
      await t.pumpAndSettle();
      final start = find.byKey(const ValueKey('reflow-word-1:1:1'));
      final end = find.byKey(const ValueKey('reflow-word-1:1:3'));
      final drag = await t.startGesture(t.getCenter(start));
      await t.pump(const Duration(milliseconds: 650));
      await drag.moveTo(t.getCenter(end));
      await t.pump();
      await drag.up();
      await t.pumpAndSettle();
      final labels = AppLocalizations.of(
        t.element(find.byType(ReflowQuranPage)),
      )!;
      await t.tap(find.text(labels.lessonMistake));
      await t.pump();
      expect(marked, ['1:1:1', '1:1:2', '1:1:3']);
      await t.pumpWidget(page(hidden: true));
      await t.pump();
      expect(start, findsNothing);
      expect(find.text(labels.lessonTextHidden), findsOneWidget);
    },
  );
}
