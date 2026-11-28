import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/lesson/confirm_exit.dart';

void main() {
  testWidgets(
    'family exit requires both confirmations and allows cancellation at either step',
    (tester) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await confirmLessonExit(context);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );
      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Open'));
      await tap(find.text('Stay in lesson'));
      expect(result, false);
      await tap(find.text('Open'));
      await tap(find.text('Continue'));
      await tap(find.text('Stay in lesson'));
      expect(result, false);
      await tap(find.text('Open'));
      await tap(find.text('Continue'));
      await tap(find.byKey(const ValueKey('call-confirm-exit')));
      expect(result, true);
    },
  );
}
