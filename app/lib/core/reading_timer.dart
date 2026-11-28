import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Only foreground time on a visible reading route contributes to the pupil's log.
class ReadingTimer extends StatefulWidget {
  final Widget child;
  final bool visible;
  const ReadingTimer({super.key, required this.child, this.visible = true});
  @override
  State<ReadingTimer> createState() => _ReadingTimerState();
}

class _ReadingTimerState extends State<ReadingTimer>
    with WidgetsBindingObserver {
  final device = const Uuid().v4();
  Timer? clock;
  bool foreground = true, recording = false;
  Future<void> pending = Future.value();
  void send(String state) {
    pending = pending.then((_) async {
      try {
        final db = Supabase.instance.client;
        if (db.auth.currentSession != null) {
          await db.rpc(
            'record_reading',
            params: {'p_device': device, 'p_state': state},
          );
        }
      } catch (_) {
        /* Offline reading remains available. */
      }
    });
  }

  void check() {
    if (!mounted) return;
    final visible =
        widget.visible &&
        foreground &&
        (ModalRoute.of(context)?.isCurrent ?? false);
    if (visible) {
      send(recording ? 'tick' : 'start');
    } else if (recording) {
      send('stop');
    }
    recording = visible;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => check());
    clock = Timer.periodic(const Duration(seconds: 20), (_) => check());
  }

  @override
  void didUpdateWidget(ReadingTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible != oldWidget.visible) check();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    check();
  }

  @override
  void dispose() {
    clock?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (recording) send('stop');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
