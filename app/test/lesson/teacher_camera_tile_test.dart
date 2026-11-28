import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/lesson/call_panel.dart';
import 'package:madrasa_platform/lesson/teacher_camera_tile.dart';

class _Video extends Fake implements lk.VideoTrack {
  @override
  bool muted = false;
}

class _Publication extends Fake implements lk.TrackPublication {
  @override
  final _Video track = _Video();
  @override
  bool muted = false;
  @override
  bool subscribed = true;
}

void main() {
  test(
    'publication and capture must both be live after reconnect or unmute',
    () {
      final pub = _Publication();
      expect(
        visibleTeacherCamera(pub, connected: true, hiding: false),
        same(pub.track),
      );
      expect(visibleTeacherCamera(pub, connected: true, hiding: true), isNull);
      expect(
        visibleTeacherCamera(pub, connected: false, hiding: false),
        isNull,
      );
      pub.muted = true;
      expect(visibleTeacherCamera(pub, connected: true, hiding: false), isNull);
      pub.muted = false;
      pub.track.muted = true;
      expect(visibleTeacherCamera(pub, connected: true, hiding: false), isNull);
      pub.track.muted = false;
      pub.subscribed = false;
      expect(visibleTeacherCamera(pub, connected: true, hiding: false), isNull);
      expect(
        visibleTeacherCamera(null, connected: true, hiding: false),
        isNull,
      );
      pub.subscribed = true;
      expect(
        visibleTeacherCamera(pub, connected: true, hiding: false),
        same(pub.track),
      );
    },
  );
  for (final reduced in [false, true]) {
    testWidgets(
      'camera texture detaches on first frame, reduced motion $reduced',
      (t) async {
        final videoKey = GlobalKey();
        Future<void> show(bool enabled) => t.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: TeacherCameraTile(
                wide: true,
                video: enabled ? SizedBox(key: videoKey) : null,
              ),
            ),
          ),
        );
        await show(true);
        expect(videoKey.currentContext, isNotNull);
        await show(false);
        expect(videoKey.currentContext, isNull);
        expect(find.byIcon(LucideIcons.videoOff), findsOneWidget);
        if (reduced) expect(t.hasRunningAnimations, isFalse);
        await show(true);
        expect(find.byIcon(LucideIcons.videoOff), findsNothing);
        expect(videoKey.currentContext, isNotNull);
        await t.pumpAndSettle();
      },
    );
  }
}
