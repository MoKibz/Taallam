import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:madrasa_platform/core/app.dart';
import 'package:madrasa_platform/core/shell/shell.dart';
import 'package:madrasa_platform/register/register_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Teacher home, word-addressable reader and editable register', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await launchMadrasa(family: false);
    final db = Supabase.instance.client;
    expect(
      Uri.parse(const String.fromEnvironment('SUPABASE_URL')).host,
      anyOf('127.0.0.1', 'localhost'),
    );
    await db.auth.signInWithPassword(
      email: 'amina@madrasa.test',
      password: 'Madrasa-Demo-2026!',
    );
    Future<void> wait(Finder target) async {
      for (int i = 0; i < 150 && target.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(target, findsWidgets);
      await tester.pump(const Duration(milliseconds: 220));
    }

    Future<void> capture(String stem) async {
      final view = tester.binding.renderViews.first;
      final picture = await (view.debugLayer! as OffsetLayer).toImage(
        Offset.zero & view.flutterView.physicalSize,
      );
      final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
      final folder = Directory(
        '${Directory.systemTemp.path}/madrasa-device-evidence',
      );
      await folder.create(recursive: true);
      await File(
        '${folder.path}/$stem.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      picture.dispose();
      debugPrint('Madrasa render: ${folder.path}/$stem.png');
    }

    Future<void> view(Size size) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      await tester.pump(const Duration(milliseconds: 400));
    }

    Future<void> tap(Finder finder) async {
      await wait(finder);
      await tester.ensureVisible(finder.first);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(finder.first);
      await tester.pump(const Duration(milliseconds: 400));
    }

    addTearDown(tester.view.reset);
    await view(const Size(1280, 832));
    await wait(find.text('Needs you'));
    await wait(find.text('In person'));
    await capture('teacher-workspace-wide');
    await tap(find.byTooltip('Settings'));
    await wait(find.text('Choose picture'));
    expect(find.text('Sign out'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MoreSheet<String>),
        matching: find.text('Register'),
      ),
      findsNothing,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(find.text('Students').first);
    await wait(find.text('Search students'));
    await tap(find.byTooltip('Sort pupils'));
    await tap(find.text('Recent lesson').last);
    await wait(find.byTooltip('Sort pupils'));
    await tap(find.widgetWithText(ShellRow, 'Maryam').first);
    await wait(find.text('Hifz'));
    await capture('teacher-students-wide');
    await tap(find.text('Classes').first);
    await wait(find.text('By learning track'));
    await tap(find.text('Calls').first);
    await wait(find.text('Recent calls'));
    await tap(find.text('Register').first);
    await wait(find.byType(RegisterScreen));
    await tap(find.text('Updates').first);
    await wait(find.text('Drafts'));
    await wait(find.text('Review parent update'));
    await tap(find.text('Today').first);
    await view(const Size(390, 844));
    await wait(find.byType(FloatingNavBar));
    await wait(find.text('Maryam'));
    await capture('teacher-workspace-phone');
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await capture('teacher-workspace-phone-dark');
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pump(const Duration(milliseconds: 400));
    await tap(find.text('Students'));
    await tester.enterText(find.byType(TextFormField), 'Mary');
    await wait(find.text('Maryam'));
    expect(find.text('Ahmed'), findsNothing);
    await tap(find.widgetWithText(ShellRow, 'Maryam'));
    await wait(find.text('Hifz'));
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 350));
    await tap(find.text('Updates'));
    await wait(find.text('Drafts'));
    await tap(find.byTooltip('More'));
    await tap(find.text('Quran reader').last);
    await wait(find.byKey(const ValueKey('quran-word-1:1:1')));
    await capture('quran-reader');
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 350));
    await tap(find.text('Today').first);
    await tap(find.text('Register').last);
    await wait(find.byType(RegisterScreen));
    await db.auth.signOut();
  });
}
