import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/marketplace/teaching_sample.dart';

void main() {
  testWidgets('demo media are bundled and require a tap to play', (
    tester,
  ) async {
    for (final type in ['reading', 'revision']) {
      final bytes = await rootBundle.load('assets/marketplace/$type.mp4');
      expect(bytes.lengthInBytes, greaterThan(10000));
      expect(
        String.fromCharCodes(
          bytes.buffer.asUint8List(bytes.offsetInBytes + 4, 4),
        ),
        'ftyp',
      );
      await tester.pumpWidget(
        MaterialApp(home: TeachingSample(source: 'demo:$type')),
      );
      expect(find.text('Watch teaching sample'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Pause video'), findsNothing);
    }
  });

  testWidgets(
    'invalid video shows retry and switching provider resets the error',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: TeachingSample(source: 'file:///private.mp4')),
      );
      await tester.tap(find.text('Watch teaching sample'));
      await tester.pump();
      expect(find.text('Video unavailable. Try again'), findsOneWidget);
      await tester.pumpWidget(
        const MaterialApp(home: TeachingSample(source: 'demo:reading')),
      );
      expect(find.text('Video unavailable. Try again'), findsNothing);
      expect(find.text('Watch teaching sample'), findsOneWidget);
    },
  );
}
