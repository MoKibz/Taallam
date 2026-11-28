import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Turns the shared page once per horizontal trackpad gesture.
class TeacherPageSwipe extends StatefulWidget {
  const TeacherPageSwipe({
    super.key,
    required this.canTurn,
    required this.onTurn,
    required this.child,
  });

  final bool Function() canTurn;
  final ValueChanged<int> onTurn;
  final Widget child;

  @override
  State<TeacherPageSwipe> createState() => _TeacherPageSwipeState();
}

class _TeacherPageSwipeState extends State<TeacherPageSwipe> {
  final _pressed = <int>{};
  Offset _pan = Offset.zero;
  bool _ignorePan = false;
  double _wheel = 0;
  bool _wheelUsed = false;
  Timer? _wheelEnd;

  void _turn(double dx) {
    if (_pressed.isNotEmpty || !widget.canTurn()) return;
    final forward = Directionality.of(context) == TextDirection.ltr
        ? dx > 0
        : dx < 0;
    widget.onTurn(forward ? 1 : -1);
  }

  void _signal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final delta = event.scrollDelta;
    if (delta.dx.abs() <= delta.dy.abs() * 1.5) return;
    _wheelEnd?.cancel();
    _wheelEnd = Timer(const Duration(milliseconds: 180), () {
      _wheel = 0;
      _wheelUsed = false;
    });
    if (!widget.canTurn() || _pressed.isNotEmpty) _wheelUsed = true;
    _wheel -= delta.dx;
    if (!_wheelUsed && _wheel.abs() >= 48) {
      _wheelUsed = true;
      _turn(_wheel);
    }
  }

  @override
  void dispose() {
    _wheelEnd?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (e) {
      _pressed.add(e.pointer);
      _ignorePan = true;
    },
    onPointerUp: (e) => _pressed.remove(e.pointer),
    onPointerCancel: (e) => _pressed.remove(e.pointer),
    onPointerSignal: _signal,
    onPointerPanZoomStart: (e) {
      _pan = Offset.zero;
      _ignorePan = _pressed.isNotEmpty || !widget.canTurn();
    },
    onPointerPanZoomUpdate: (e) {
      _pan = e.localPan;
      if ((e.scale - 1).abs() > .01 || !widget.canTurn()) _ignorePan = true;
    },
    onPointerPanZoomEnd: (e) {
      if (!_ignorePan &&
          _pan.dx.abs() >= 60 &&
          _pan.dx.abs() > _pan.dy.abs() * 1.5) {
        _turn(_pan.dx);
      }
    },
    child: widget.child,
  );
}
