import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/core/invitation/native_gate.dart';
import 'package:madrasa_platform/core/local_ui_review.dart';

void main() {
  test('Review mode accepts only explicit local HTTP origins', () {
    for (final url in [
      'http://127.0.0.1:54321',
      'http://localhost',
      'https://[::1]:54321',
    ]) {
      expect(isReviewLoopback(Uri.parse(url)), isTrue, reason: url);
    }
    for (final url in [
      'https://localhost.example',
      'https://127.0.0.1@public.example',
      'https://example@127.0.0.1',
      'file://localhost/app',
      'https://madrasa.khubaib.me/api',
      'http://192.168.0.10',
    ]) {
      expect(isReviewLoopback(Uri.parse(url)), isFalse, reason: url);
    }
  });

  testWidgets('Local review opens the same chooser directly', (tester) async {
    var checkedInvitation = false;
    String? selected;
    await tester.pumpWidget(
      NativeDemoGate(
        origin: Uri.parse('http://localhost:54321'),
        localReview: true,
        restore: (_) async {
          checkedInvitation = true;
          return null;
        },
        signedOut: () => const Stream.empty(),
        open: (role) async {
          selected = role;
          return const SizedBox();
        },
      ),
    );
    for (final role in ['Teacher', 'Student', 'Parent']) {
      expect(find.text(role), findsOneWidget);
    }
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Parent'));
    await tester.pumpAndSettle();
    expect(selected, 'parent');
    expect(checkedInvitation, isFalse);
  });
}
