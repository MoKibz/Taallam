import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/quran/word_overlay.dart';

void main() {
  testWidgets(
    'initial and unchanged annotations are still; only a change reveals',
    (t) async {
      Widget host({required bool stop, required bool reduced}) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Center(
            child: SizedBox(
              width: 120,
              height: 60,
              child: QuranWordOverlay(
                start: true,
                end: stop,
                style: WordHighlight.mistake,
              ),
            ),
          ),
        ),
      );
      QuranMarkerPainter mark() => t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<QuranMarkerPainter>()
          .single;
      await t.pumpWidget(host(stop: false, reduced: false));
      expect(mark().progress.value, 1);
      await t.pumpWidget(host(stop: true, reduced: false));
      expect(mark().progress.value, 0);
      await t.pump(const Duration(milliseconds: 70));
      final during = mark().progress.value;
      expect(during, inExclusiveRange(0, 1));
      await t.pumpWidget(host(stop: true, reduced: false));
      expect(mark().progress.value, during);
      await t.pumpAndSettle();
      expect(mark().progress.isCompleted, true);
      await t.pumpWidget(host(stop: false, reduced: true));
      expect(mark().progress.value, 1);
      expect(t.binding.hasScheduledFrame, false);
    },
  );

  testWidgets(
    'a short RTL reveal only paints the right tip; single word keeps two colours',
    (t) async {
      await t.runAsync(() async {
        Future<Color> sample(double progress, int x, int y) async {
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          QuranMarkerPainter(
            start: true,
            end: true,
            mistake: false,
            repeated: false,
            selected: false,
            startColor: Colors.yellow,
            endColor: Colors.red,
            mistakeColor: Colors.orange,
            progress: AlwaysStoppedAnimation(progress),
          ).paint(canvas, const Size(120, 60));
          final picture = recorder.endRecording();
          final img = await picture.toImage(120, 60);
          final bytes = (await img.toByteData(
            format: ui.ImageByteFormat.rawStraightRgba,
          ))!;
          final i = (y * 120 + x) * 4;
          final c = Color.fromARGB(
            bytes.getUint8(i + 3),
            bytes.getUint8(i),
            bytes.getUint8(i + 1),
            bytes.getUint8(i + 2),
          );
          img.dispose();
          picture.dispose();
          return c;
        }

        expect((await sample(.15, 110, 34)).a, greaterThan(0));
        expect((await sample(.15, 12, 34)).a, 0);
        final start = await sample(1, 100, 34), end = await sample(1, 12, 34);
        expect(start.g, greaterThan(end.g));
        expect(start.a, lessThan(1));
        expect(end.a, lessThan(1));
      });
    },
  );
}
