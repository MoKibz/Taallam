import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/lesson/teacher_page_swipe.dart';

void main() {
  testWidgets(
    'live trackpad turns once, excluding pinch, marking drags and role or zoom restrictions',
    (tester) async {
      final turns = <int>[];
      var allowed = true;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: TeacherPageSwipe(
            canTurn: () => allowed,
            onTurn: turns.add,
            child: const ColoredBox(color: Color(0xffffffff)),
          ),
        ),
      );
      const where = Offset(100, 100);
      final pad = await tester.createGesture(kind: PointerDeviceKind.trackpad);
      Future<void> swipe(Offset pan, {double scale = 1}) async {
        await pad.panZoomStart(where);
        await pad.panZoomUpdate(where, pan: pan, scale: scale);
        await pad.panZoomEnd();
      }

      await swipe(const Offset(85, 2));
      await swipe(const Offset(-95, 3));
      await swipe(const Offset(20, 100));
      await swipe(const Offset(80, 3), scale: 1.2);
      allowed = false;
      await swipe(const Offset(80, 3));
      allowed = true;
      final mouse = await tester.startGesture(
        where,
        kind: PointerDeviceKind.mouse,
      );
      await mouse.moveBy(const Offset(100, 0));
      await swipe(const Offset(90, 0));
      await mouse.up();
      expect(turns, [1, -1]);
      for (var count = 0; count < 5; count++) {
        await tester.sendEventToBinding(
          const PointerScrollEvent(
            position: where,
            scrollDelta: Offset(-25, 0),
          ),
        );
      }
      expect(turns, [1, -1, 1]);
      await tester.pump(const Duration(milliseconds: 200));
    },
  );
}
