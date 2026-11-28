import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:madrasa_platform/core/appearance.dart';
import 'package:madrasa_platform/core/theme.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'original follows system and the chosen logo palette survives reload',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await loadAppearance();
      expect(beigeAppearance.value, isFalse);
      await tester.pumpWidget(
        ValueListenableBuilder<bool>(
          valueListenable: beigeAppearance,
          builder: (_, beige, _) => MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: madrasaTheme(Brightness.light, beige),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => chooseAppearance(context),
                  child: Text(
                    'Choose',
                    style: TextStyle(color: context.colors.accent),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Taallam beige'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.text('Choose')).style!.color,
        const Color(0xff973f01),
      );
      final ctx = tester.element(find.text('Choose'));
      expect(ctx.colors.paper, const Color(0xfff5e6c8));
      beigeAppearance.value = false;
      await loadAppearance();
      expect(beigeAppearance.value, isTrue);
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Original · system colours'));
      await tester.pumpAndSettle();
      expect(ctx.colors, manuscript);
    },
  );
}
