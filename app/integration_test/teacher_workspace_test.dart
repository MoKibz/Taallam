import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:madrasa_platform/core/app.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Teacher home, word-addressable reader and editable register', (
    tester,
  ) async {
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

    await wait(find.text('My pupils'));
    await wait(find.text('Maryam'));
    await capture('teacher-workspace');
    final reader = find.widgetWithText(OutlinedButton, 'Quran reader');
    if (reader.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(reader);
    }
    await tester.pump(const Duration(milliseconds: 250));
    debugPrint('Opening reader');
    await tester.tap(reader.hitTestable());
    await wait(find.byKey(const ValueKey('quran-word-1:1:1')));
    await capture('quran-reader');
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 350));
    final reg = find.widgetWithText(OutlinedButton, 'Register');
    if (reg.hitTestable().evaluate().isEmpty) await tester.ensureVisible(reg);
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(reg.hitTestable());
    await wait(find.text('Register'));
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 350));
    await db.auth.signOut();
  });
}
