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
    'partial verse range shows both complete credited verse translations',
    (tester) async {
      final page = await QuranData.page(1);
      final selected = [
        page.words.lastWhere((word) => word.verse == '1:1'),
        page.words.firstWhere((word) => word.verse == '1:2'),
      ];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: QuranWordMeaning(words: selected, onClose: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final verse in ['1:1', '1:2']) {
        expect(find.text('Verse $verse'), findsOneWidget);
        expect(find.text(QuranData.translationForVerse(verse)), findsOneWidget);
      }
      expect(find.textContaining('ClearQuran.com'), findsOneWidget);
      await tester.tap(find.text('Word by word'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('unavailable in this edition'),
        findsOneWidget,
      );
      expect(find.text('Verse 1:2'), findsNothing);
    },
  );

}
