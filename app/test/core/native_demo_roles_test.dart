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
          redeem: (_, role) async => 'ticket-$role',
          signedOut: () => signedOut.stream,
          open: (role, ticket) async {
            expect(ticket, 'ticket-$role');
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
}
