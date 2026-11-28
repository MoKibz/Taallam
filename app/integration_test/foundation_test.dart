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
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder.first);
        await tester.pumpAndSettle();
        await tester.tap(finder.first);
        await tester.pumpAndSettle();
      }

      if (family) {
        final name = login.split('.').first;
        await wait(name[0].toUpperCase() + name.substring(1));
        if (login.contains('.')) {
          await wait('Last six lessons');
        } else {
          await wait('Read');
          if (login == 'ahmed') await wait('Ayah 1–7');
        }
        await tap(find.byTooltip('Options'));
      } else if (login == 'admin') {
        await wait('My pupils');
        await wait('Ahmed');
        await tap(find.byTooltip('Sign out'));
        await wait('Sign in');
        continue;
      } else {
        await wait('Today');
        if (login == 'amina') {
          await tap(find.text('Students'));
          await wait('Ahmed');
          await wait('Maryam');
          await wait('Zayd');
        }
        await tap(find.byTooltip('More'));
      }
      await tap(find.text('Sign out'));
      await wait('Sign in');
    }
  });
}
