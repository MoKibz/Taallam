import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/profile/profile_labels.dart';

Future<List<String>> _labels(WidgetTester tester, Locale locale) async {
  late List<String> out;
  final value = DateTime(2026, 11, 28, 17, 30);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          out = [localDay(context, value), localTime(context, value)];
          return const SizedBox();
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return out;
}

void main() {
  testWidgets('English days are UK style and times are 24-hour', (
    tester,
  ) async {
    expect(await _labels(tester, const Locale('en')), ['Sat 28 Nov', '17:30']);
  });

  testWidgets('Arabic and Urdu use their own day and month names', (
    tester,
  ) async {
    for (final code in ['ar', 'ur']) {
      final [day, time] = await _labels(tester, Locale(code));
      expect(day, isNot(contains('Nov')));
      expect(day, isNotEmpty);
      expect(time, isNot(contains('PM')));
    }
  });
}
