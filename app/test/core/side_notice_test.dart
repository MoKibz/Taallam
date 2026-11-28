import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/core/side_notice.dart';

void main() {
  testWidgets(
    'A notice can be closed, repeated errors stay quiet and different notices still appear',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (c) => Column(
                children: [
                  for (final value in ['one', 'two'])
                    TextButton(
                      onPressed: () => showSideNotice(c, value),
                      child: Text('Show $value'),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Show one'));
      await t.pumpAndSettle();
      expect(find.text('one'), findsOneWidget);
      await t.tap(find.byTooltip('Close'));
      await t.pumpAndSettle();
      await t.tap(find.text('Show one'));
      await t.pumpAndSettle();
      expect(find.text('one'), findsNothing);
      await t.tap(find.text('Show two'));
      await t.pumpAndSettle();
      expect(find.text('two'), findsOneWidget);
      await t.pump(const Duration(seconds: 7));
      await t.pump();
      expect(find.text('two'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    },
  );
}
