import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/auth/student_navigation.dart';
import 'package:madrasa_platform/core/shell/shell.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'pupil tabs retain reading position, keep the call listener mounted and return Home on Back',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final calls = GlobalKey();
      final reader = GlobalKey();
      bool? visible;
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: StudentNavigation(
            calls: (_) => SizedBox(key: calls),
            recap: () => const Text("Recap content"),
            home: (profile) =>
                TextButton(onPressed: profile, child: const Text('Homework')),
            reader: (active) {
              visible = active;
              return TextField(key: reader);
            },
            profile: (visits) => Text('Settings, visit $visits'),
          ),
        ),
      );
      final listener = calls.currentContext;
      expect(find.byType(FloatingNavBar), findsOneWidget);
      expect(find.text('Homework'), findsOneWidget);
      expect(reader.currentContext, isNull);
      await t.tap(find.text('Quran'));
      await t.pumpAndSettle();
      expect(visible, isTrue);
      final readerContext = reader.currentContext;
      await t.enterText(find.byType(TextField), 'page 53');
      await t.tap(find.text('Profile'));
      await t.pumpAndSettle();
      expect(visible, isFalse);
      expect(find.text('Settings, visit 1'), findsOneWidget);
      expect(calls.currentContext, same(listener));
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Homework'), findsOneWidget);
      t.view.physicalSize = const Size(1240, 844);
      await t.pumpAndSettle();
      expect(find.byType(RailItem), findsNWidgets(4));
      await t.tap(find.text('Quran'));
      await t.pumpAndSettle();
      expect(reader.currentContext, same(readerContext));
      expect(find.text('page 53'), findsOneWidget);
      await t.tap(find.text('Recap'));
      await t.pumpAndSettle();
      expect(find.text('Recap content'), findsOneWidget);
      expect(calls.currentContext, same(listener));
    },
  );
}
