import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/quran/quran_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await QuranData.load();
    await QuranData.page(1);
  });

  testWidgets(
    'mouse selects words in either direction with mark first and translation last',
    (tester) async {
      List<String>? marked;
      (String, String)? range;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: QuranPage(
              page: 1,
              layout: MushafLayout.madani15,
              onMarkSelection: (words) => marked = words,
              onSetReadingRange: (a, b) => range = (a, b),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> drag(String from, String to) async {
        Offset center(String id) =>
            tester.getCenter(find.byKey(ValueKey('quran-word-$id')));
        final start = center(from), end = center(to);
        final pointer = await tester.startGesture(
          start,
          kind: PointerDeviceKind.mouse,
        );
        for (final part in [.25, .5, .75, 1.0]) {
          await pointer.moveTo(Offset.lerp(start, end, part)!);
          await tester.pump();
        }
        await pointer.up();
        await tester.pumpAndSettle();
      }

      await drag('1:1:3', '1:1:1');
      final mark = find.text('Mark a mistake');
      final translate = find.text('English verse translation');
      expect(
        tester.getCenter(mark).dy,
        lessThan(tester.getCenter(translate).dy),
      );
      await tester.tap(mark);
      expect(marked, ['1:1:1', '1:1:2', '1:1:3']);
      await drag('1:1:1', '1:1:3');
      await tester.tap(find.text('Set reading range'));
      expect(range, ('1:1:1', '1:1:3'));
      await drag('1:1:1', '1:1:3');
      await tester.tap(translate);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(QuranData.translationForVerse('1:1')), findsOneWidget);
      expect(find.text('Verse 1:1'), findsOneWidget);
      await tester.tap(find.text('Word by word'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('unavailable in this edition'),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close'), findsNothing);
    },
  );
  testWidgets(
    'hold and drag selects a phrase on touch; scrolling dismisses the bubble',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: QuranPage(page: 1, layout: MushafLayout.madani15),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final start = tester.getCenter(
        find.byKey(const ValueKey('quran-word-1:1:1')),
      );
      final end = tester.getCenter(
        find.byKey(const ValueKey('quran-word-1:1:3')),
      );
      final touch = await tester.startGesture(start);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await touch.moveTo(end);
      await tester.pump();
      await touch.up();
      await tester.pump();
      expect(find.byTooltip('Close'), findsOneWidget);
      expect(find.text('Mark a mistake'), findsNothing);
      await tester.sendEventToBinding(
        PointerScrollEvent(position: end, scrollDelta: const Offset(0, 32)),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Close'), findsNothing);
    },
  );
}
