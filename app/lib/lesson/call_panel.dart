import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/app_localizations.dart';
import '../core/theme.dart';
import 'call_status_card.dart';
import 'call_issue.dart';
import 'teacher_camera_tile.dart';
import '../models/models.dart';

lk.VideoTrack? visibleTeacherCamera(
  lk.TrackPublication? camera, {
  required bool connected,
  required bool hiding,
}) {
  if (!connected ||
      hiding ||
      camera == null ||
      camera.muted ||
      !camera.subscribed) {
    return null;
  }
  final track = camera.track;
  return track is lk.VideoTrack && !track.muted ? track : null;
}

/// Commands act on the currently connected local participant. A parent can
/// subscribe to media but is never given a publishing command.
class LessonMediaControls extends ChangeNotifier {
  _CallPanelState? _panel;
  double get pupilVolume =>
      _panel?.room?.remoteParticipants.values
          .where((p) => p.metadata == 'student')
          .firstOrNull
          ?.audioLevel ??
      0;
  bool get canMute => _panel?.mayPublish == true;
  bool get canUseCamera => canMute && _panel?.supportsTeacherCamera == true;
  bool get microphoneOn =>
      _panel?.room?.localParticipant?.isMicrophoneEnabled() == true;
  bool get cameraOn =>
      _panel?.room?.localParticipant?.isCameraEnabled() == true;
  Future<void> toggleMic() async {
    if (canMute) await _panel!.toggle(camera: false);
  }

  Future<void> toggleCamera() async {
    if (canUseCamera) await _panel!.toggle(camera: true);
  }

  void update() => notifyListeners();
}

class CallPanel extends StatefulWidget {
  @visibleForTesting
  static Future<void> Function(lk.LocalParticipant)? testStudentMicrophone;
  const CallPanel({
    super.key,
    required this.session,
    required this.role,
    required this.refreshLesson,
    required this.controls,
    required this.teacherName,
    this.wide = false,
  });
  final String teacherName;
  final bool wide;
  final LessonMediaControls controls;
  final Future<bool> Function() refreshLesson;
  final LessonSession session;
  final UserRole role;
  @override
  State<CallPanel> createState() => _CallPanelState();
}

class _CallPanelState extends State<CallPanel> {
  final client = Supabase.instance.client;
  lk.Room? room;
  bool connecting = true, failed = false, roomEnded = false;
  int generation = 0;
  final setup = CallMediaSetup();
  CallIssue? terminalIssue;
  CallIssue? get issue => terminalIssue ?? setup.pending.firstOrNull;
  bool get busyMedia => connecting || operating;

  void report(CallIssue issue, Object error) {
    debugPrint('Lesson media: ${issue.name} (${error.runtimeType})');
  }

  Future<void> retryIssue() async {
    if (busyMedia || roomEnded) return;
    final current = issue;
    if (current == null) return;
    if (terminalIssue != null || room == null) {
      await connect();
      return;
    }
    operating = true;
    changed();
    try {
      await enable(room!, current);
    } finally {
      operating = false;
      changed();
    }
  }

  Future<void> enable(lk.Room current, CallIssue stage) async {
    await setup.run(
      stage,
      () async {
        switch (stage) {
          case CallIssue.microphone:
            final override = widget.role == UserRole.student
                ? CallPanel.testStudentMicrophone
                : null;
            final local = current.localParticipant!;
            if (override == null) {
              await local.setMicrophoneEnabled(true);
            } else {
              await override(local);
            }
          case CallIssue.camera:
            await current.localParticipant!.setCameraEnabled(true);
          case CallIssue.lessonJoin:
            await client.rpc(
              'join_lesson',
              params: {'p_session': widget.session.id},
            );
          default:
            throw StateError('Unsupported media stage');
        }
      },
      active: () =>
          mounted &&
          room == current &&
          current.connectionState == lk.ConnectionState.connected,
      onError: report,
    );
  }

  @override
  void initState() {
    super.initState();
    widget.controls._panel = this;
    unawaited(connect());
  }

  Future<void> connect() async {
    final attempt = ++generation;
    setState(() {
      connecting = true;
      failed = false;
      terminalIssue = null;
      setup.pending.clear();
      roomEnded = false;
    });
    final old = room;
    room = null;
    var stage = CallIssue.token;
    await release(old);
    if (!mounted || generation != attempt) return;
    try {
      final response = await client.functions.invoke(
        'livekit-token',
        body: {'session_id': widget.session.id},
      );
      if (!mounted || generation != attempt) return;
      final url = response.data['url'] as String;
      final token = response.data['token'] as String;
      stage = CallIssue.network;
      final next = lk.Room();
      room = next;
      // Room notifies on local and remote publication, subscription, mute,
      // participant and reconnect events. Resolve the camera afresh each time.
      next.addListener(changed);
      next.events.on<lk.RoomDisconnectedEvent>((event) async {
        if (!mounted || room != next || generation != attempt) return;
        final deleted = event.reason == lk.DisconnectReason.roomDeleted;
        setState(() {
          roomEnded = deleted;
          connecting = !deleted;
        });
        var ended = false;
        try {
          ended = await widget.refreshLesson().timeout(
            const Duration(seconds: 3),
          );
        } catch (_) {
          // A server-deleted room is final even when the database is unreachable.
        }
        if (!mounted || room != next || generation != attempt) return;
        setState(() {
          roomEnded = deleted || ended;
          failed = !roomEnded;
          terminalIssue = roomEnded ? null : CallIssue.disconnected;
          connecting = false;
        });
      });
      await next.connect(url, token);
      if (!mounted || generation != attempt) return;
      for (final step in lessonMediaSteps(
        widget.role,
        teacherCamera: supportsTeacherCamera,
      )) {
        await enable(next, step);
      }
    } catch (error) {
      if (!mounted || generation != attempt) return;
      final bad = room;
      room = null;
      await release(bad);
      if (!mounted || generation != attempt) return;
      report(stage, error);
      setState(() {
        failed = true;
        terminalIssue = stage;
      });
    } finally {
      if (mounted && generation == attempt) {
        connecting = false;
        changed();
      }
    }
  }

  // The native family bundles deliberately omit camera permissions.
  bool get supportsTeacherCamera =>
      widget.role == UserRole.teacher &&
      (kIsWeb ||
          (defaultTargetPlatform != TargetPlatform.iOS &&
              defaultTargetPlatform != TargetPlatform.android));

  bool operating = false;
  bool hidingLocalCamera = false;
  bool get mayPublish =>
      !operating &&
      !connecting &&
      !failed &&
      !roomEnded &&
      widget.role != UserRole.parent &&
      room?.connectionState == lk.ConnectionState.connected;
  Future<void> toggle({required bool camera}) async {
    final local = room?.localParticipant;
    if (!mayPublish || local == null || (camera && !supportsTeacherCamera)) {
      return;
    }
    operating = true;
    final disablingCamera = camera && local.isCameraEnabled();
    hidingLocalCamera = disablingCamera;
    changed();
    try {
      if (camera) {
        await local.setCameraEnabled(!disablingCamera);
      } else {
        await local.setMicrophoneEnabled(!local.isMicrophoneEnabled());
      }
      if (mounted && local == room?.localParticipant) {
        setup.pending.remove(camera ? CallIssue.camera : CallIssue.microphone);
      }
    } catch (error) {
      if (mounted && local == room?.localParticipant) {
        final stage = camera ? CallIssue.camera : CallIssue.microphone;
        setup.pending.add(stage);
        report(stage, error);
      }
    } finally {
      hidingLocalCamera = false;
      operating = false;
      changed();
    }
  }

  void changed() {
    if (mounted) {
      setState(() {});
      widget.controls.update();
    }
  }

  Future<void> release(lk.Room? value) async {
    if (value == null) return;
    value.removeListener(changed);
    try {
      await value.disconnect();
    } finally {
      await value.dispose();
    }
  }

  @override
  void dispose() {
    generation++;
    if (widget.controls._panel == this) widget.controls._panel = null;
    unawaited(release(room));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (roomEnded) return Text(l.lessonEnded);
    final currentIssue = issue;
    final problem = currentIssue == null
        ? null
        : CallStatusCard(
            issue: currentIssue,
            onRetry: busyMedia ? null : retryIssue,
          );
    if (problem != null &&
        room?.connectionState != lk.ConnectionState.connected) {
      return problem;
    }
    const camera = lk.TrackSource.camera;
    final lk.TrackPublication? publication = widget.role == UserRole.teacher
        ? room?.localParticipant?.getTrackPublicationBySource(camera)
        : room?.remoteParticipants[widget.session.teacherId]
              ?.getTrackPublicationBySource(camera);
    final track = visibleTeacherCamera(
      publication,
      connected: room?.connectionState == lk.ConnectionState.connected,
      hiding: hidingLocalCamera,
    );
    final parentHere =
        room?.remoteParticipants.values.any((p) => p.metadata == 'parent') ??
        false;
    final waiting =
        widget.role == UserRole.teacher && widget.session.joinedAt == null;
    final status = connecting
        ? l.lessonConnecting
        : room?.connectionState == lk.ConnectionState.reconnecting
        ? l.lessonReconnecting
        : waiting
        ? l.lessonWaiting
        : l.lessonConnected;
    final tile = DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.callBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: widget.wide ? double.infinity : 72,
          height: widget.wide ? 150 : 48,
          child: TeacherCameraTile(
            wide: widget.wide,
            video: track != null
                ? lk.VideoTrackRenderer(track, key: ObjectKey(track))
                : null,
          ),
        ),
      ),
    );
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.teacherName, style: Theme.of(context).textTheme.titleSmall),
        Text(status, style: Theme.of(context).textTheme.bodySmall),
        if (parentHere)
          Text(
            l.lessonParentHere,
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
    final details = widget.wide
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [tile, const SizedBox(height: 8), info],
          )
        : Row(
            children: [
              tile,
              const SizedBox(width: 12),
              Expanded(child: info),
            ],
          );
    if (problem == null) return details;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [details, const SizedBox(height: 8), problem],
    );
  }
}
