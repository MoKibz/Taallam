import 'dart:async';

import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/app_localizations.dart';
import '../models/models.dart';

class CallPanel extends StatefulWidget {
  const CallPanel({super.key, required this.session, required this.role});
  final LessonSession session;
  final UserRole role;
  @override
  State<CallPanel> createState() => _CallPanelState();
}

class _CallPanelState extends State<CallPanel> {
  final client = Supabase.instance.client;
  lk.Room? room;
  bool connecting = true, failed = false;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    unawaited(connect());
  }

  Future<void> connect() async {
    final attempt = ++generation;
    setState(() {
      connecting = true;
      failed = false;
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
      await next.connect(
        response.data['url'] as String,
        response.data['token'] as String,
      );
      if (!mounted || generation != attempt) return;
      if (widget.role == UserRole.student) {
        await next.localParticipant!.setMicrophoneEnabled(true);
        if (!mounted || generation != attempt) return;
        await client.rpc(
          'join_lesson',
          params: {'p_session': widget.session.id},
        );
      } else if (widget.role == UserRole.teacher) {
        await next.localParticipant!.setMicrophoneEnabled(true);
        if (!mounted || generation != attempt) return;
        await next.localParticipant!.setCameraEnabled(true);
      }
    } catch (error) {
      if (!mounted || generation != attempt) return;
      final bad = room;
      room = null;
      await release(bad);
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted && generation == attempt) setState(() => connecting = false);
    }
  }

  void changed() {
    if (mounted) setState(() {});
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
    unawaited(release(room));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (failed ||
        (!connecting &&
            room?.connectionState == lk.ConnectionState.disconnected)) {
      return ListTile(
        leading: const Icon(Icons.phone_disabled_outlined),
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
    return Row(
      children: [
        if (track is lk.VideoTrack)
          SizedBox(width: 112, height: 84, child: lk.VideoTrackRenderer(track)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                connecting
                    ? l.lessonConnecting
                    : waiting
                    ? l.lessonWaiting
                    : l.lessonConnected,
              ),
              if (parentHere && widget.role == UserRole.teacher)
                Text(l.lessonParentHere),
            ],
          ),
        ),
      ],
    );
  }
}
