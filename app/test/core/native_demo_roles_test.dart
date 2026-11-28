import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/core/invitation/native_gate.dart';

void main() {
  testWidgets(
    'An invited device opens each demo account from its role button',
    (tester) async {
      final signedOut = StreamController<void>.broadcast();
      final opened = <String>[];
      await tester.pumpWidget(
        NativeDemoGate(
          origin: Uri.https('example.invalid'),
          restore: (_) async => const Duration(hours: 1),
          signedOut: () => signedOut.stream,
          open: (role) async {
            opened.add(role);
            return Directionality(
              textDirection: TextDirection.ltr,
              child: Text('opened $role'),
            );
          },
        ),
      );
      await tester.pumpAndSettle();
      for (final role in ['Teacher', 'Student', 'Parent']) {
        await tester.tap(find.text(role));
        await tester.pumpAndSettle();
        expect(find.text('opened ${role.toLowerCase()}'), findsOneWidget);
        signedOut.add(null);
        await tester.pumpAndSettle();
        expect(find.text('Choose a demo account'), findsOneWidget);
      }
      expect(opened, ['teacher', 'student', 'parent']);
      await tester.pumpWidget(const SizedBox());
      await signedOut.close();
    },
  );
  testWidgets('expiry keeps the open workspace and gates the next role', (
    t,
  ) async {
    final signouts = StreamController<void>.broadcast();
    await t.pumpWidget(
      NativeDemoGate(
        origin: Uri.https('example.invalid'),
        restore: (_) async => const Duration(seconds: 10),
        signedOut: () => signouts.stream,
        open: (role) async => const Directionality(
          textDirection: TextDirection.ltr,
          child: Text('Workspace'),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Student'));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 11));
    expect(find.text('Workspace'), findsOneWidget);
    signouts.add(null);
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Choose a demo account'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await signouts.close();
  });
}
