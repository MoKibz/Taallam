import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/quran/continuous_reader.dart';
import 'package:madrasa_platform/quran/quran_page.dart';
import 'package:madrasa_platform/quran/reader_marker_colors.dart';
import 'package:madrasa_platform/quran/reader_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await QuranData.load();
    await QuranData.page(1);
  });
  testWidgets(
    'homework keeps the last word as well as the first, even when they coincide',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const ReaderScreen(wordId: '1:1:2', rangeEnd: '1:1:2'),
        ),
      );
      await tester.pumpAndSettle();
      final reader = tester.widget<ContinuousQuranPages>(
        find.byType(ContinuousQuranPages),
      );
      expect((reader.wordId, reader.rangeEnd), ('1:1:2', '1:1:2'));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('reading ink can be reversed and restored on startup', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await ReaderMarkerColors.load();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ReaderMarkerColors(
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => chooseReaderMarkers(context),
              child: Text(
                'Choose',
                style: TextStyle(color: ReaderMarkerColors.of(context).start),
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.widget<Text>(find.text('Choose')).style!.color,
      const Color(0xffecc441),
    );
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Red start · Yellow end'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text('Choose')).style!.color,
      const Color(0xffe35a60),
    );
    expect(
      (await SharedPreferences.getInstance()).getString('reader.markerPalette'),
      'redYellow',
    );
    await ReaderMarkerColors.load();
    await tester.pump();
    expect(
      tester.widget<Text>(find.text('Choose')).style!.color,
      const Color(0xffe35a60),
    );
  });
}
