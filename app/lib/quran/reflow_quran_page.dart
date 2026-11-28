import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import 'quran_page.dart';

/// Wraps source words at the available width. All actions use the original IDs.
class ReflowQuranPage extends StatefulWidget {
  const ReflowQuranPage({
    super.key,
    required this.page,
    required this.layout,
    this.fontScale = 1,
    this.highlights = const {},
    this.hidden = false,
    this.highlightedVerse,
    this.onWordTap,
    this.onMarkSelection,
    this.onSetReadingRange,
    this.onFontScaleChanged,
    this.onPageTurn,
    this.initialWord,
  });
  final int page;
  final MushafLayout layout;
  final double fontScale;
  final String? highlightedVerse, initialWord;
  final Map<String, WordHighlight> highlights;
  final bool hidden;
  final ValueChanged<String>? onWordTap;
  final ValueChanged<List<String>>? onMarkSelection;
  final void Function(String first, String last)? onSetReadingRange;
  final ValueChanged<double>? onFontScaleChanged;
  final ValueChanged<int>? onPageTurn;
  @override
  State<ReflowQuranPage> createState() => _ReflowQuranPageState();
}

class _ReflowQuranPageState extends State<ReflowQuranPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController size;
  @override
  void initState() {
    super.initState();
    size = AnimationController.unbounded(vsync: this, value: widget.fontScale)
      ..addListener(() {
        anchor();
        setState(() {});
      });
  }

  final scroll = ScrollController();
  final viewport = GlobalKey();
  final keys = <String, GlobalKey>{};
  late Future<PrintedPage> data = QuranData.page(widget.page, widget.layout);
  final touches = <int, Offset>{};
  double pinchDistance = 0, pinchStart = 1;
  Offset? focal, swipeOrigin;
  Offset padPan = Offset.zero;
  bool padScaled = false;
  void endSwipe(Offset delta) {
    if (!dragging &&
        delta.dx.abs() >= 60 &&
        delta.dx.abs() > delta.dy.abs() * 1.5) {
      widget.onPageTurn?.call(delta.dx > 0 ? 1 : -1);
    }
  }

  int first = -1, last = -1;
  bool actions = false, dragging = false, initialPositioned = false;
  String? anchorId;
  double anchorY = 0;

  Rect? bounds(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void anchor() {
    if (anchorId != null) return;
    final frame = bounds(viewport);
    if (frame == null) return;
    final target = focal ?? frame.center;
    double best = double.infinity;
    for (final entry in keys.entries) {
      final rect = bounds(entry.value);
      if (rect == null || !rect.overlaps(frame)) continue;
      final distance = (rect.center - target).distanceSquared;
      if (distance < best) {
        best = distance;
        anchorId = entry.key;
        anchorY = rect.center.dy;
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients || anchorId == null) return;
      final rect = bounds(keys[anchorId]);
      anchorId = null;
      if (rect == null) return;
      final position = scroll.position;
      scroll.jumpTo(
        (scroll.offset + rect.center.dy - anchorY).clamp(
          0.0,
          position.maxScrollExtent,
        ),
      );
    });
  }

  @override
  void didUpdateWidget(ReflowQuranPage old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page || old.layout != widget.layout) {
      data = QuranData.page(widget.page, widget.layout);
      keys.clear();
      initialPositioned = false;
      first = last = -1;
      dragging = false;
      if (scroll.hasClients) scroll.jumpTo(0);
    }
    if (old.fontScale != widget.fontScale) {
      if (touches.length >= 2 ||
          padScaled ||
          MediaQuery.disableAnimationsOf(context)) {
        size.value = widget.fontScale;
      } else {
        size.animateTo(
          widget.fontScale,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  void close() {
    if (first >= 0 && mounted) {
      setState(() {
        first = last = -1;
        dragging = false;
      });
    }
  }

  void select(int index, {bool tools = false, bool hold = false}) {
    swipeOrigin = null;
    HapticFeedback.selectionClick();
    setState(() {
      first = last = index;
      actions = tools;
      dragging = hold;
    });
  }

  void move(Offset point, List<QuranWord> words) {
    if (!dragging) return;
    for (var i = 0; i < words.length; i++) {
      if (bounds(keys[words[i].id])?.contains(point) == true) {
        if (last != i) setState(() => last = i);
        return;
      }
    }
  }

  @override
  void dispose() {
    size.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (widget.hidden) return Center(child: Text(l.lessonTextHidden));
    return FutureBuilder<PrintedPage>(
      future: data,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snap.hasData) return Center(child: Text(l.quranPageUnavailable));
        final words = snap.requireData.words;
        final lo = math.min(first, last), hi = math.max(first, last);
        final selected = lo >= 0 && hi < words.length
            ? words.sublist(lo, hi + 1)
            : <QuranWord>[];
        final teacherTools =
            widget.onSetReadingRange != null || widget.onMarkSelection != null;
        if (!initialPositioned && widget.initialWord != null) {
          initialPositioned = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final word = keys[widget.initialWord]?.currentContext;
            if (word != null) Scrollable.ensureVisible(word, alignment: .35);
          });
        }
        return Listener(
          key: viewport,
          onPointerDown: (e) {
            if (e.kind != PointerDeviceKind.touch) return;
            touches[e.pointer] = e.position;
            swipeOrigin = touches.length == 1 ? e.position : null;
            if (touches.length == 2) {
              pinchDistance =
                  (touches.values.first - touches.values.last).distance;
              pinchStart = widget.fontScale;
              setState(() {
                first = last = -1;
              });
            }
          },
          onPointerMove: (e) {
            if (!touches.containsKey(e.pointer)) return;
            touches[e.pointer] = e.position;
            if (touches.length == 2 && pinchDistance > 0) {
              final a = touches.values.first, b = touches.values.last;
              focal = (a + b) / 2;
              widget.onFontScaleChanged?.call(
                (pinchStart * (a - b).distance / pinchDistance).clamp(.75, 3.0),
              );
            }
          },
          onPointerUp: (e) {
            if (touches.remove(e.pointer) != null && touches.isEmpty) {
              if (swipeOrigin case final origin?) endSwipe(e.position - origin);
              swipeOrigin = null;
              focal = null;
              setState(() {});
            }
          },
          onPointerPanZoomStart: (e) {
            padPan = Offset.zero;
            padScaled = false;
            pinchStart = widget.fontScale;
          },
          onPointerPanZoomUpdate: (e) {
            padPan = e.pan;
            if ((e.scale - 1).abs() > .01) {
              padScaled = true;
              focal = e.position;
              widget.onFontScaleChanged?.call(
                (pinchStart * e.scale).clamp(.75, 3.0),
              );
            }
          },
          onPointerPanZoomEnd: (_) {
            if (!padScaled) endSwipe(padPan);
            padScaled = false;
            focal = null;
          },
          onPointerCancel: (e) {
            swipeOrigin = null;
            touches.remove(e.pointer);
            focal = null;
          },
          child: LayoutBuilder(
            builder: (context, box) => Stack(
              children: [
                Positioned.fill(
                  child: NotificationListener<ScrollUpdateNotification>(
                    onNotification: (event) {
                      if (first >= 0 && !dragging) {
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => close(),
                        );
                      }
                      return false;
                    },
                    child: SingleChildScrollView(
                      controller: scroll,
                      physics: touches.length == 2
                          ? const NeverScrollableScrollPhysics()
                          : null,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                      child: Wrap(
                        textDirection: TextDirection.rtl,
                        spacing: 5,
                        runSpacing: 6,
                        children: [
                          for (var i = 0; i < words.length; i++)
                            Listener(
                              key: keys.putIfAbsent(words[i].id, GlobalKey.new),
                              onPointerMove: (e) {
                                if (e.kind == PointerDeviceKind.mouse &&
                                    e.buttons == kPrimaryMouseButton &&
                                    teacherTools &&
                                    e.delta.distance > 0) {
                                  if (!dragging) {
                                    select(i, tools: true, hold: true);
                                  }
                                  move(e.position, words);
                                }
                              },
                              onPointerUp: (_) {
                                if (dragging) setState(() => dragging = false);
                              },
                              child: GestureDetector(
                                key: ValueKey('reflow-word-${words[i].id}'),
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  if (dragging || touches.length > 1) return;
                                  if (widget.onWordTap != null) {
                                    widget.onWordTap!(words[i].id);
                                  } else {
                                    select(i);
                                  }
                                },
                                onLongPressStart: (_) =>
                                    select(i, tools: teacherTools, hold: true),
                                onLongPressMoveUpdate: (e) =>
                                    move(e.globalPosition, words),
                                onLongPressEnd: (_) =>
                                    setState(() => dragging = false),
                                child: DecoratedBox(
                                  decoration:
                                      widget.highlights.containsKey(
                                            words[i].id,
                                          ) ||
                                          words[i].verse ==
                                              widget.highlightedVerse ||
                                          (i >= lo && i <= hi)
                                      ? quranHighlightDecoration(
                                          context,
                                          widget.highlights[words[i].id],
                                        )
                                      : const BoxDecoration(),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                      vertical: 2,
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        words[i].text,
                                        textDirection: TextDirection.rtl,
                                        style: TextStyle(
                                          fontFamily:
                                              widget.layout ==
                                                  MushafLayout.indopak15
                                              ? QuranData.indopakFontFamily
                                              : null,
                                          fontSize: 32 * size.value,
                                          height: 1.75,
                                          color: context.colors.ink,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (selected.isNotEmpty && !dragging)
                  Builder(
                    builder: (context) {
                      final frame = bounds(viewport),
                          word = bounds(keys[selected.last.id]);
                      final preferredTop = frame == null || word == null
                          ? 0.0
                          : word.bottom - frame.top + 5;
                      final below = box.maxHeight - preferredTop;
                      final placeAbove =
                          below < 130 && preferredTop > box.maxHeight / 2;
                      final room = placeAbove
                          ? preferredTop - (word?.height ?? 0) - 10
                          : below;
                      return PositionedDirectional(
                        start: 8,
                        end: 8,
                        top: placeAbove
                            ? null
                            : preferredTop.clamp(0, box.maxHeight),
                        bottom: placeAbove
                            ? (box.maxHeight -
                                      preferredTop +
                                      (word?.height ?? 0) +
                                      10)
                                  .clamp(0, box.maxHeight)
                            : null,
                        child: Align(
                          alignment: Alignment.center,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: 320,
                              maxHeight: math.max(0, math.min(235, room)),
                            ),
                            child: TapRegion(
                              onTapOutside: (_) => close(),
                              child: actions
                                  ? Material(
                                      elevation: 4,
                                      borderRadius: BorderRadius.circular(16),
                                      child: SingleChildScrollView(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (widget.onMarkSelection != null)
                                              ListTile(
                                                title: Text(l.lessonMistake),
                                                onTap: () {
                                                  close();
                                                  widget.onMarkSelection!(
                                                    selected
                                                        .map((w) => w.id)
                                                        .toList(),
                                                  );
                                                },
                                              ),
                                            if (widget.onSetReadingRange !=
                                                null)
                                              ListTile(
                                                title: Text(l.lessonRange),
                                                onTap: () {
                                                  close();
                                                  widget.onSetReadingRange!(
                                                    selected.first.id,
                                                    selected.last.id,
                                                  );
                                                },
                                              ),
                                            ListTile(
                                              title: Text(
                                                l.quranEnglishTranslation,
                                              ),
                                              onTap: () => setState(
                                                () => actions = false,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : QuranWordMeaning(
                                      key: ValueKey((
                                        selected.first.id,
                                        selected.last.id,
                                      )),
                                      layout: widget.layout,
                                      words: selected,
                                      onClose: close,
                                    ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
