import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/quran/continuous_reader.dart';
import 'package:madrasa_platform/quran/quran_page.dart';
import 'package:madrasa_platform/quran/reflow_quran_page.dart';

Widget host(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: Scaffold(body: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await QuranData.load();
    await QuranData.page(1);
    await QuranData.page(604);
    await QuranData.page(1, MushafLayout.indopak15);
  });

  for (final layout in [MushafLayout.madani15, MushafLayout.indopak15]) {
    for (final flowing in [true, false]) {
      testWidgets(
        'overlapping start, stop and errors in $layout flowing=$flowing',
        (t) async {
          const word = '1:1:1';
          final page = flowing
              ? ReflowQuranPage(
                  page: 1,
                  layout: layout,
                  rangeStart: word,
                  rangeEnd: word,
                  highlights: const {word: WordHighlight.mistake},
                  markCounts: const {word: 3},
                )
              : QuranPage(
                  page: 1,
                  layout: layout,
                  rangeStart: word,
                  rangeEnd: word,
                  highlights: const {word: WordHighlight.mistake},
                  markCounts: const {word: 3},
                );
          await t.pumpWidget(host(page));
          if (layout == MushafLayout.indopak15) {
            for (
              var frame = 0;
              frame < 20 && find.byType(QuranWordOverlay).evaluate().isEmpty;
              frame++
            ) {
              await t.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 15)),
              );
              await t.pump(const Duration(milliseconds: 40));
            }
          }
          await t.pumpAndSettle();
          final overlay = find.byWidgetPredicate(
            (w) => w is QuranWordOverlay && w.start && w.end && w.count == 3,
          );
          expect(overlay, findsOneWidget);
          expect(
            t.widget<QuranWordOverlay>(overlay).style,
            WordHighlight.mistake,
          );
          expect(
            find.descendant(of: overlay, matching: find.text('×3')),
            findsOneWidget,
          );
        },
      );
    }
  }

  testWidgets(
    'desktop wheel moves a zoomed final page to both edges without zoom drift',
    (t) async {
      Widget last(bool enlarged) => host(
        QuranPage(page: 604, layout: MushafLayout.madani15, enlarged: enlarged),
      );
      await t.pumpWidget(last(false));
      await t.pumpAndSettle();
      await t.pumpWidget(last(true));
      await t.pumpAndSettle();
      final viewer = t.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      final transform = viewer.transformationController!;
      final size = t.getSize(find.byType(InteractiveViewer));
      final center = t.getCenter(find.byType(InteractiveViewer));
      Future<void> wheel(double distance) async {
        await t.sendEventToBinding(
          PointerScrollEvent(
            kind: PointerDeviceKind.mouse,
            position: center,
            scrollDelta: Offset(0, distance),
          ),
        );
        await t.pump();
      }

      await wheel(10000);
      expect(transform.value.getMaxScaleOnAxis(), 2);
      expect(transform.value.getTranslation().y, closeTo(-size.height, .01));
      await wheel(10000);
      expect(transform.value.getTranslation().y, closeTo(-size.height, .01));
      await wheel(-10000);
      expect(transform.value.getTranslation().y, 0);
    },
  );

  testWidgets(
    'continuous zoom keeps the last Madani page reachable and scrollable',
    (t) async {
      final key = GlobalKey<ContinuousQuranPagesState>();
      final seen = <int>[];
      await t.pumpWidget(
        host(
          ContinuousQuranPages(
            key: key,
            pages: const [603, 604],
            initialPage: 604,
            layout: MushafLayout.madani15,
            fitWidth: false,
            onPageChanged: seen.add,
            onZoomChanged: (_) {},
          ),
        ),
      );
      await t.pumpAndSettle();
      for (var i = 0; i < 5; i++) {
        key.currentState!.stepZoom(1);
        await t.pumpAndSettle();
      }
      final controller = t.widget<ListView>(find.byType(ListView)).controller!;
      final at = t.getCenter(find.byType(ListView));
      Future<void> wheel(double dy) async {
        await t.sendEventToBinding(
          PointerScrollEvent(
            kind: PointerDeviceKind.mouse,
            position: at,
            scrollDelta: Offset(0, dy),
          ),
        );
        await t.pumpAndSettle();
      }

      await wheel(10000);
      expect(controller.position.extentAfter, 0);
      final end = controller.offset;
      await wheel(1000);
      expect(controller.offset, end);
      await wheel(-100);
      expect(controller.offset, lessThan(end));
      expect(seen, everyElement(isIn([603, 604])));
    },
  );
}
