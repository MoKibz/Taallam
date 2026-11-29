import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'quran_page.dart';

/// A single lazy vertical scroll surface for the printed edition. The raster,
/// word hits and highlights all use the same scaled source rectangle.
class ContinuousQuranPages extends StatefulWidget {
  const ContinuousQuranPages({
    super.key,
    required this.pages,
    required this.initialPage,
    required this.layout,
    required this.fitWidth,
    required this.onPageChanged,
    required this.onZoomChanged,
    this.wordId,
    this.rangeEnd,
    this.highlightedVerse,
    this.highlights = const {},
  });
  final List<int> pages;
  final int initialPage;
  final MushafLayout layout;
  final bool fitWidth;
  final String? wordId, highlightedVerse, rangeEnd;
  final Map<String, WordHighlight> highlights;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<ContinuousQuranPages> createState() => ContinuousQuranPagesState();
}

class ContinuousQuranPagesState extends State<ContinuousQuranPages>
    with SingleTickerProviderStateMixin {
  late final AnimationController _zoomAnimation;
  @override
  void initState() {
    super.initState();
    _zoomAnimation =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 170),
        )..addListener(
          () => _zoom(
            _startScale +
                (_targetScale - _startScale) *
                    Curves.easeOutCubic.transform(_zoomAnimation.value),
            _focal,
          ),
        );
  }

  double _targetScale = 1;
  double get _ratio => QuranData.pageAspectRatio(_current, widget.layout);
  ScrollController? _scroll;
  late int _current = widget.initialPage;
  Size _viewport = Size.zero;
  double _baseWidth = 0, _scale = 1, _panX = 0;
  double? _pendingOffset;
  bool _offsetScheduled = false;
  final _touches = <int, Offset>{};
  Offset? _swipeOrigin;
  double _pinchDistance = 0, _startScale = 1, _startPixels = 0, _startPan = 0;
  Offset _focal = Offset.zero;
  Offset _padPan = Offset.zero;
  bool _padScaled = false;
  bool _pinched = false, _selecting = false;
  double _wheelDelta = 0;
  Timer? _wheelReset;
  bool _turned = false;
  // Keep the fine page seam proportional so the focal anchor scales with it.
  double get _extent => (_baseWidth / _ratio + 6) * _scale;
  double get _pixels =>
      _pendingOffset ?? (_scroll?.hasClients == true ? _scroll!.offset : 0);
  double get _panLimit =>
      math.max(0, (_baseWidth * _scale - _viewport.width) / 2);

  @override
  void dispose() {
    _wheelReset?.cancel();
    _zoomAnimation.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  void _offsetAfterLayout(double pixels) {
    _pendingOffset = pixels;
    if (_offsetScheduled) return;
    _offsetScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _offsetScheduled = false;
      final target = _pendingOffset;
      _pendingOffset = null;
      if (!mounted || _scroll?.hasClients != true || target == null) return;
      final p = _scroll!.position;
      _scroll!.jumpTo(target.clamp(p.minScrollExtent, p.maxScrollExtent));
      _reportPage();
    });
  }

  void _reportPage() {
    if (_scroll?.hasClients != true || _pendingOffset != null || _extent <= 0) {
      return;
    }
    final y = _scroll!.offset + math.min(_viewport.height * .4, _extent / 2);
    final index = (y / _extent).floor().clamp(0, widget.pages.length - 1);
    final number = widget.pages[index];
    if (_current != number) {
      _current = number;
      widget.onPageChanged(number);
    }
  }

  void go(int number) {
    final index = widget.pages.indexOf(number);
    if (index < 0 || _scroll?.hasClients != true) return;
    final to = (index * _extent).clamp(0.0, _scroll!.position.maxScrollExtent);
    if ((_pixels - to).abs() <= _extent * 1.05 &&
        !MediaQuery.disableAnimationsOf(context)) {
      _scroll!.animateTo(
        to,
        duration: MadrasaMotion.pageTurn,
        curve: MadrasaMotion.standardCurve,
      );
    } else {
      _scroll!.jumpTo(to);
    }
  }

  void _turn(double dx) {
    final forward = dx > 0;
    final next = widget.pages.indexOf(_current) + (forward ? 1 : -1);
    if (next >= 0 && next < widget.pages.length) go(widget.pages[next]);
  }

  void _beginZoom(Offset focal) {
    _zoomAnimation.stop();
    _focal = focal;
    _startPixels = _pixels;
    _startPan = _panX;
    _startScale = _scale;
  }

  void _zoom(double requested, Offset focal) {
    final newScale = requested.clamp(1.0, 5.0);
    final factor = newScale / _startScale;
    final zoomChanged = (_scale > 1.01) != (newScale > 1.01);
    setState(() {
      _scale = newScale;
      final center = _viewport.width / 2;
      _panX = (focal.dx - center - (_focal.dx - center - _startPan) * factor)
          .clamp(-_panLimit, _panLimit);
      _offsetAfterLayout((_startPixels + _focal.dy) * factor - focal.dy);
    });
    if (zoomChanged) widget.onZoomChanged(newScale > 1.01);
  }

  void stepZoom(int direction) {
    final scale = _zoomAnimation.isAnimating ? _targetScale : _scale;
    _animateZoom((scale + direction * .25).clamp(1.0, 5.0));
  }

  void fitPage() => _animateZoom(1);

  void _animateZoom(double target) {
    _beginZoom(_viewport.center(Offset.zero));
    _targetScale = target;
    if (MediaQuery.disableAnimationsOf(context)) {
      _zoom(target, _focal);
    } else {
      _zoomAnimation.forward(from: 0);
    }
  }

  void _horizontalPan(double dx) {
    if (_panLimit <= 0 || dx == 0) return;
    setState(() => _panX = (_panX + dx).clamp(-_panLimit, _panLimit));
  }

  void _down(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.touch &&
        event.kind != PointerDeviceKind.stylus) {
      return;
    }
    _touches[event.pointer] = event.localPosition;
    if (_touches.length == 1) {
      _swipeOrigin = event.localPosition;
      _pinched = false;
      _selecting = false;
    } else if (_touches.length == 2) {
      final a = _touches.values.first, b = _touches.values.last;
      _pinched = true;
      _swipeOrigin = null;
      _pinchDistance = (a - b).distance;
      _beginZoom((a + b) / 2);
      setState(() {});
    }
  }

  void _move(PointerMoveEvent event) {
    if (!_touches.containsKey(event.pointer)) return;
    _touches[event.pointer] = event.localPosition;
    if (_touches.length == 2 && _pinchDistance > 0) {
      final a = _touches.values.first, b = _touches.values.last;
      _zoom(_startScale * (a - b).distance / _pinchDistance, (a + b) / 2);
    } else if (!_pinched && !_selecting && _scale > 1.01) {
      _horizontalPan(event.localDelta.dx);
    }
  }

  void _release(int id, Offset? end) {
    if (_touches.remove(id) == null) return;
    if (_touches.isNotEmpty) return;
    final origin = _swipeOrigin;
    if (!_pinched &&
        !_selecting &&
        origin != null &&
        end != null &&
        _scale <= 1.01) {
      final delta = end - origin;
      if (delta.dx.abs() > 60 && delta.dx.abs() > delta.dy.abs() * 1.5) {
        _turn(delta.dx);
      }
    }
    if (_pinched) setState(() => _pinched = false);
    _swipeOrigin = null;
  }

  void _signal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    final dx = -e.scrollDelta.dx;
    if (_scale > 1.01) {
      _horizontalPan(dx);
      return;
    }
    if (dx.abs() <= e.scrollDelta.dy.abs()) return;
    _wheelReset?.cancel();
    _wheelReset = Timer(const Duration(milliseconds: 180), () {
      _turned = false;
      _wheelDelta = 0;
    });
    _wheelDelta += dx;
    if (!_turned && _wheelDelta.abs() >= 48) {
      _turned = true;
      _turn(_wheelDelta);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final previousExtent = _extent;
      _viewport = box.biggest;
      final usableWidth = math.max(1.0, _viewport.width - 16);
      _baseWidth = widget.fitWidth
          ? usableWidth
          : math.min(usableWidth, math.max(1.0, _viewport.height - 8) * _ratio);
      if (_scroll == null) {
        _scroll = ScrollController(
          initialScrollOffset: widget.pages.indexOf(_current) * _extent,
        )..addListener(_reportPage);
      } else if (previousExtent != _extent && previousExtent > 0) {
        _offsetAfterLayout(_pixels / previousExtent * _extent);
        _panX = _panX.clamp(-_panLimit, _panLimit);
      }
      return Listener(
        key: const ValueKey('continuous-quran-scroll'),
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: (e) => _release(e.pointer, e.localPosition),
        onPointerCancel: (e) => _release(e.pointer, null),
        onPointerSignal: _signal,
        onPointerPanZoomStart: (e) {
          _padPan = Offset.zero;
          _padScaled = false;
          _beginZoom(e.localPosition);
        },
        onPointerPanZoomUpdate: (e) {
          _padPan = e.localPan;
          if (_padScaled || (e.scale - 1).abs() > .01) {
            _padScaled = true;
            _zoom(_startScale * e.scale, e.localPosition + e.localPan);
          } else {
            if (_scale > 1.01) _horizontalPan(e.localPanDelta.dx);
            if (_scroll?.hasClients == true &&
                (_scale > 1.01 || _padPan.dy.abs() >= _padPan.dx.abs())) {
              final position = _scroll!.position;
              final target = (position.pixels - e.localPanDelta.dy).clamp(
                position.minScrollExtent,
                position.maxScrollExtent,
              );
              if (target != position.pixels) _scroll!.jumpTo(target);
            }
          }
        },
        onPointerPanZoomEnd: (e) {
          if (!_padScaled &&
              _scale <= 1.01 &&
              _padPan.dx.abs() >= 60 &&
              _padPan.dx.abs() > _padPan.dy.abs() * 1.5) {
            _turn(_padPan.dx);
          }
        },
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {...ScrollConfiguration.of(context).dragDevices}
              ..remove(PointerDeviceKind.trackpad),
          ),
          child: ListView.builder(
            controller: _scroll,
            physics: _pinched
                ? const NeverScrollableScrollPhysics()
                : const ClampingScrollPhysics(),
            itemExtent: _extent,
            padding: EdgeInsets.only(
              bottom: math.max(0, _viewport.height - _extent),
            ),
            itemCount: widget.pages.length,
            itemBuilder: (context, i) => Padding(
              padding: EdgeInsets.only(bottom: 6 * _scale),
              child: QuranPage(
                key: ValueKey(widget.pages[i]),
                page: widget.pages[i],
                layout: widget.layout,
                onRangeGestureStarted: () => _selecting = true,
                readerArtWidth: _baseWidth * _scale,
                readerPanX: _panX,
                highlightedVerse: widget.highlightedVerse,
                rangeStart: widget.wordId,
                rangeEnd: widget.rangeEnd,
                highlights: {
                  ?widget.wordId: WordHighlight.start,
                  ...widget.highlights,
                },
              ),
            ),
          ),
        ),
      );
    },
  );
}
