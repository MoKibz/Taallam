import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/l10n/call_issue_strings.dart';
import 'package:madrasa_platform/lesson/call_issue.dart';
import 'package:madrasa_platform/lesson/call_status_card.dart';
import 'package:madrasa_platform/lesson/compact_call_header.dart';

void main() {
  for (final locale in ['en', 'ar', 'ur']) {
    testWidgets(
      'call recovery fits the side panel in $locale and retries the affected device',
      (tester) async {
        var retries = 0;
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(locale),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 236,
                  child: MediaQuery(
                    data: const MediaQueryData(
                      textScaler: TextScaler.linear(1.5),
                    ),
                    child: CallStatusCard(
                      issue: CallIssue.camera,
                      onRetry: () => retries++,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final finder = find.byType(CallStatusCard);
        final copy = callIssueText(tester.element(finder), CallIssue.camera);
        final detail = tester.getRect(find.text(copy.detail));
        final retry = find.text(copy.action);
        expect(detail.width, greaterThan(195));
        expect(tester.getTopLeft(retry).dy, greaterThan(detail.bottom));
        await tester.tap(retry);
        expect(retries, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'compact lesson puts recovery above controls and keeps the page visible',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 440);
      addTearDown(tester.view.reset);
      const marker = ValueKey('printed-page');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                CompactCallHeader(
                  panel: CallStatusCard(
                    issue: CallIssue.network,
                    onRetry: () {},
                  ),
                  controls: [
                    IconButton(icon: const Icon(Icons.mic), onPressed: () {}),
                  ],
                ),
                const Expanded(child: SizedBox.expand(key: marker)),
              ],
            ),
          ),
        ),
      );
      final action = find.text('Reconnect');
      final message = find.textContaining('public Wi-Fi');
      final bounds = tester.getRect(message);
      expect(bounds.width, greaterThan(250));
      expect(tester.getTopLeft(action).dy, greaterThan(bounds.bottom));
      expect(tester.getSize(find.byKey(marker)).height, greaterThan(250));
      expect(tester.takeException(), isNull);
    },
  );
}
