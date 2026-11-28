import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/core/invitation/native_gate.dart';
import 'package:madrasa_platform/quran/reader_screen.dart';

void main() {
  testWidgets('Bundled reader opens before contacting the demo or signing in', (
    tester,
  ) async {
    var openedAccount = false;
    await tester.pumpWidget(
      NativeDemoGate(
        origin: Uri.https('example.invalid'),
        signedOut: () => const Stream.empty(),
        open: (_, _) async {
          openedAccount = true;
          return const SizedBox();
        },
      ),
    );
    await tester.tap(find.text('Open Quran'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ReaderScreen), findsOneWidget);
    expect(openedAccount, isFalse);
  });
}
