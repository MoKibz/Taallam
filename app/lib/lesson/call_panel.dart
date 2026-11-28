import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/app_localizations.dart';
import '../core/theme.dart';
import '../core/avatars.dart';
import '../models/models.dart';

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
      roomEnded = false;
    });
    final old = room;
    room = null;
    await release(old);
    try {
      final response = await client.functions.invoke(
        'livekit-token',
        body: {'session_id': widget.session.id},
      );
      if (!mounted || generation != attempt) return;
      final next = lk.Room();
      room = next;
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
          connecting = false;
        });
      });
      await next.connect(
        response.data['url'] as String,
        response.data['token'] as String,
      );
      if (!mounted || generation != attempt) return;
      if (widget.role == UserRole.student) {
        final student = next.localParticipant!;
        final testPublisher = CallPanel.testStudentMicrophone;
        if (testPublisher == null) {
          await student.setMicrophoneEnabled(true);
        } else {
          await testPublisher(student);
        }
        if (!mounted || generation != attempt) return;
        await client.rpc(
          'join_lesson',
          params: {'p_session': widget.session.id},
        );
      } else if (widget.role == UserRole.teacher) {
        await next.localParticipant!.setMicrophoneEnabled(true);
        if (!mounted || generation != attempt) return;
        if (supportsTeacherCamera) {
          await next.localParticipant!.setCameraEnabled(true);
        }
      }
    } catch (error) {
      if (!mounted || generation != attempt) return;
      final bad = room;
      room = null;
      await release(bad);
      if (mounted) setState(() => failed = true);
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
    changed();
    try {
      if (camera) {
        await local.setCameraEnabled(!local.isCameraEnabled());
      } else {
        await local.setMicrophoneEnabled(!local.isMicrophoneEnabled());
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.lessonMediaError),
          ),
        );
      }
    } finally {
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
    if (failed) {
      return ListTile(
        leading: const Icon(LucideIcons.phoneOff),
        title: Text(l.lessonMediaError),
        trailing: TextButton(onPressed: connect, child: Text(l.retry)),
      );
    }
    final track = widget.role == UserRole.teacher
        ? room?.localParticipant?.videoTrackPublications.firstOrNull?.track
        : room
              ?.remoteParticipants[widget.session.teacherId]
              ?.videoTrackPublications
              .firstOrNull
              ?.track;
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
          child: track is lk.VideoTrack
              ? lk.VideoTrackRenderer(track)
              : Center(
                  child: TeacherAvatar(
                    name: widget.teacherName,
                    size: widget.wide ? 48 : 32,
                  ),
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
    return widget.wide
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
  }
}
