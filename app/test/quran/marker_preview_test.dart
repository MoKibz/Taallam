import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/quran/quran_page.dart';

void main() {
  testWidgets(
    'licensed printed passage renders the range and its corrections',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(690, 1100);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.runAsync(() async {
        await QuranData.page(3);
      });
      final capture = GlobalKey();
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: RepaintBoundary(
            key: capture,
            child: const Scaffold(
              body: QuranPage(
                page: 3,
                layout: MushafLayout.madani15,
                rangeStart: '2:6:2',
                rangeEnd: '2:6:7',
                highlights: {
                  '2:6:4': WordHighlight.mistake,
                  '2:6:10': WordHighlight.repeated,
                },
              ),
            ),
          ),
        ),
      );
      await t.pump();
      final context = capture.currentContext!;
      await t.runAsync(
        () => precacheImage(AssetImage(QuranData.imageAsset(3)), context),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('quran-word-2:6:4')), findsOneWidget);
      const target = String.fromEnvironment('MARKER_PREVIEW_PNG');
      if (target.isNotEmpty) {
        final boundary = context.findRenderObject()! as RenderRepaintBoundary;
        await t.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1.5);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(target).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    },
  );
}
