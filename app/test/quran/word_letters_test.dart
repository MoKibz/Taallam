import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/quran/quran_data.dart';
import 'package:madrasa_platform/quran/word_letters.dart';

void main() {
  testWidgets('a printed vowel mark copies exactly as published', (
    tester,
  ) async {
    final page = await tester.runAsync(
      () => QuranData.page(1, MushafLayout.indopak15),
    );
    final word = page!.words.first.text;
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = call.arguments['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showWordLetters(
              context,
              word,
              fontFamily: QuranData.indopakFontFamily,
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SelectableText>(find.byType(SelectableText)).data,
      word,
    );
    final letters = word.runes.toList();
    expect(find.byType(ChoiceChip), findsNWidgets(letters.length));
    final mark = letters.indexWhere(
      (value) => value >= 0x64b && value <= 0x652,
    );
    expect(mark, greaterThanOrEqualTo(0));
    await tester.tap(find.byType(ChoiceChip).at(mark));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(copied, String.fromCharCode(letters[mark]));
  });
}
