import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:madrasa_platform/core/app.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const family = bool.fromEnvironment('TEST_FAMILY');
  testWidgets('Seed roles reach the matching home and pupil record', (
    tester,
  ) async {
    await launchMadrasa(family: family);
    Future<void> wait(String label) async {
      for (var i = 0; i < 80 && find.text(label).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.text(label), findsWidgets, reason: label);
      await tester.pumpAndSettle();
    }

    if (Supabase.instance.client.auth.currentSession != null) {
      await Supabase.instance.client.auth.signOut();
    }
    for (final login
        in family
            ? [
                'ahmed',
                'maryam',
                'zayd',
                'ahmed.parent',
                'maryam.parent',
                'zayd.parent',
              ]
            : ['admin', 'amina', 'yusuf', 'bilal']) {
      await wait('Sign in');
      await tester.enterText(
        find.byType(TextField).first,
        '$login@madrasa.test',
      );
      await tester.enterText(find.byType(TextField).last, 'Madrasa-Demo-2026!');
      final signIn = find.widgetWithText(FilledButton, 'Sign in');
      await tester.ensureVisible(signIn);
      await tester.pumpAndSettle();
      await tester.tap(signIn);
      final section = family
          ? (login.contains('.') ? 'My children' : 'Learning record')
          : 'My pupils';
      await wait(section);
      if (login == 'amina' || login == 'ahmed' || login == 'ahmed.parent') {
        await wait('Ahmed');
        if (login == 'amina') {
          await tester.tap(find.widgetWithText(ListTile, 'Ahmed').first);
        }
        await wait('Today’s task');
        await wait('1:1:1 – 1:7:3');
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Sign out'));
      await wait('Sign in');
    }
  });
}
