import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import '../l10n/meaning_strings.dart';
import '../l10n/word_letter_strings.dart';
import 'word_letters.dart';
import 'word_overlay.dart';
import 'printed_art.dart';
import 'foundation_page.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import 'quran_data.dart';
import 'references.dart';
export '../models/models.dart' show MushafLayout;
export 'quran_data.dart' show QuranData, QuranSurah, QuranWord, PrintedPage;

export 'word_overlay.dart' show WordHighlight, QuranWordOverlay;

class QuranPage extends StatefulWidget {
  const QuranPage({
    super.key,
    required this.page,
    required this.layout,
    this.highlights = const {},
    this.rangeStart,
    this.rangeEnd,
    this.markCounts = const {},
    this.hidden = false,
    this.onWordTap,
    this.onWordLongPress,
    this.onMarkSelection,
    this.onRangeGestureStarted,
    this.onSetReadingRange,
    this.onRangePicked,
    this.highlightedVerse,
    this.fitWidth = false,
    this.enlarged = false,
    this.onZoomChanged,
    this.readerArtWidth,
    this.readerPanX = 0,
  });
  final int page;
  final MushafLayout layout;
  final Map<String, WordHighlight> highlights;
  final String? rangeStart, rangeEnd;
  final Map<String, int> markCounts;
  final bool hidden;
  final ValueChanged<String>? onWordTap, onWordLongPress;
  final ValueChanged<List<String>>? onMarkSelection;
  final VoidCallback? onRangeGestureStarted;
  final void Function(String first, String last)? onSetReadingRange;
  final void Function(String first, String last)? onRangePicked;
  final String? highlightedVerse;
  final bool fitWidth, enlarged;
  final ValueChanged<bool>? onZoomChanged;

  /// A continuous reader owns the shared zoom scale and scroll position.
  final double? readerArtWidth;
  final double readerPanX;

  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  Future<PrintedPage>? _page;

  final _transform = TransformationController();
  final _viewport = GlobalKey();
  final _printedArea = GlobalKey();
  ScrollPosition? _scroll;
  QuranWord? _selected, _end;
  bool _dragging = false, _actions = false;
  Offset _anchor = Offset.zero;
  bool _zoomed = false;
  Set<String> _newMarks = const {};

  @override
  void initState() {
    super.initState();
    _transform.addListener(_zoomChanged);
  }

  void _zoomChanged() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    _zoomed = zoomed;
    widget.onZoomChanged?.call(zoomed);
  }

  @override
  void didUpdateWidget(QuranPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _newMarks =
        oldWidget.page == widget.page &&
            oldWidget.layout == widget.layout &&
            !oldWidget.hidden &&
            !widget.hidden
        ? {
            if (widget.rangeStart != null &&
                widget.rangeStart != oldWidget.rangeStart)
              widget.rangeStart!,
            if (widget.rangeEnd != null &&
                widget.rangeEnd != oldWidget.rangeEnd)
              widget.rangeEnd!,
            for (final entry in widget.highlights.entries)
              if (entry.value != oldWidget.highlights[entry.key]) entry.key,
          }
        : const {};
    if (oldWidget.page != widget.page ||
        oldWidget.layout != widget.layout ||
        oldWidget.hidden != widget.hidden) {
      _page = null;
      _selected = null;
      _transform.value = Matrix4.identity();
    } else if (oldWidget.enlarged != widget.enlarged &&
        _zoomed != widget.enlarged) {
      final box = _viewport.currentContext?.findRenderObject() as RenderBox?;
      final center = box == null ? Offset.zero : box.size.center(Offset.zero);
      _selected = null;
      _transform.value = widget.enlarged
          ? (Matrix4.identity()
              ..translateByDouble(-center.dx, -center.dy, 0, 1)
              ..scaleByDouble(2, 2, 1, 1))
          : Matrix4.identity();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll == _scroll) return;
    _scroll?.removeListener(_dismissMeaning);
    _scroll = scroll;
    _scroll?.addListener(_dismissMeaning);
  }

  @override
  void dispose() {
    _scroll?.removeListener(_dismissMeaning);
    _transform.dispose();
    super.dispose();
  }

  // Mouse wheels pan the currently magnified paper. InteractiveViewer handles
  // native trackpad scrolling and pinch gestures itself.
  void _wheel(PointerSignalEvent event, Size viewport, Size content) {
    _dismissMeaning();
    if (widget.readerArtWidth != null ||
        event is! PointerScrollEvent ||
        event.kind != PointerDeviceKind.mouse) {
      return;
    }
    final matrix = _transform.value;
    final scale = matrix.getMaxScaleOnAxis();
    final origin = matrix.getTranslation();
    final keys = HardwareKeyboard.instance;
    var nextScale = scale;
    var x = origin.x - event.scrollDelta.dx;
    var y = origin.y - event.scrollDelta.dy;
    if (keys.isControlPressed || keys.isMetaPressed) {
      nextScale = (scale * math.exp(-event.scrollDelta.dy / 240)).clamp(
        1.0,
        5.0,
      );
      final at = event.localPosition;
      x = at.dx - (at.dx - origin.x) * nextScale / scale;
      y = at.dy - (at.dy - origin.y) * nextScale / scale;
    }
    _transform.value = Matrix4.identity()
      ..translateByDouble(
        x.clamp(math.min(0.0, viewport.width - content.width * nextScale), 0.0),
        y.clamp(
          math.min(0.0, viewport.height - content.height * nextScale),
          0.0,
        ),
        0,
        1,
      )
      ..scaleByDouble(nextScale, nextScale, 1, 1);
  }

  void _select(
    QuranWord word,
    BuildContext target,
    ValueChanged<String>? action,
  ) {
    HapticFeedback.selectionClick();
    if (action != null) {
      _dismissMeaning();
      action(word.id);
      return;
    }
    final box = target.findRenderObject() as RenderBox;
    final viewport = _viewport.currentContext!.findRenderObject() as RenderBox;
    setState(() {
      _anchor = viewport.globalToLocal(
        box.localToGlobal(box.size.center(Offset.zero)),
      );
      _end = null;
      _actions = false;
      _dragging = false;
      _selected = _selected?.id == word.id ? null : word;
    });
  }

  void _dismissMeaning() {
    if (_selected == null || !mounted) return;
    setState(() {
      _selected = null;
      _end = null;
      _actions = false;
      _dragging = false;
    });
  }

  void _startSelection(QuranWord word, Offset global) {
    widget.onRangeGestureStarted?.call();
    final box = _viewport.currentContext!.findRenderObject() as RenderBox;
    HapticFeedback.selectionClick();
    setState(() {
      _selected = _end = word;
      _dragging = true;
      _actions = false;
      _anchor = box.globalToLocal(global);
    });
  }

  void _extendSelection(
    Offset global,
    PrintedPage page,
    Map<String, Rect> hits,
  ) {
    if (!_dragging || _selected == null) return;
    final ink = _printedArea.currentContext!.findRenderObject() as RenderBox;
    final point =
        ink.globalToLocal(global) / (ink.size.width / page.size.width);
    final end = page.words
        .where((word) => hits[word.id]!.contains(point))
        .firstOrNull;
    if (end == null || end.id == _end?.id) return;
    final viewport = _viewport.currentContext!.findRenderObject() as RenderBox;
    setState(() {
      _end = end;
      _anchor = viewport.globalToLocal(global);
    });
  }

  void _finishSelection() {
    if (!_dragging) return;
    final picked = widget.onRangePicked;
    if (picked != null && _selected != null && _end != null) {
      picked(_selected!.id, _end!.id);
      _dismissMeaning();
      return;
    }
    setState(() {
      _dragging = false;
      _actions =
          widget.onMarkSelection != null || widget.onSetReadingRange != null;
    });
  }

  _MeaningPosition _popupPosition(List<QuranWord> words, double scale) {
    final viewport = _viewport.currentContext!.findRenderObject() as RenderBox;
    final ink = _printedArea.currentContext!.findRenderObject() as RenderBox;
    final bounds = words
        .map((w) => w.box)
        .reduce((a, b) => a.expandToInclude(b));
    Offset local(Offset corner) =>
        viewport.globalToLocal(ink.localToGlobal(corner * scale));
    final selection = Rect.fromPoints(
      local(bounds.topLeft),
      local(bounds.bottomRight),
    );
    var visible = Offset.zero & viewport.size;
    final scroll = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (scroll is RenderBox && scroll.hasSize) {
      visible = visible.intersect(
        Rect.fromPoints(
          viewport.globalToLocal(scroll.localToGlobal(Offset.zero)),
          viewport.globalToLocal(
            scroll.localToGlobal(scroll.size.bottomRight(Offset.zero)),
          ),
        ),
      );
    }
    return _MeaningPosition(
      _anchor,
      selection,
      visible.isEmpty ? Offset.zero & viewport.size : visible,
    );
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    if (widget.hidden) return Center(child: Text(labels.quranTextHidden));
    if (widget.layout == MushafLayout.indopak13) {
      return Center(child: Text(labels.quranLayoutUnavailable));
    }
    return FutureBuilder<PrintedPage>(
      future: _page ??= QuranData.page(widget.page, widget.layout),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData) {
          return Center(
            child: Text(
              snapshot.error is RangeError
                  ? labels.quranPageUnavailable
                  : labels.unavailable,
            ),
          );
        }
        final page = snapshot.requireData;
        final hits = _wordHitAreas(page.words);
        final firstIndex = _selected == null
            ? -1
            : page.words.indexOf(_selected!);
        final endIndex = _end == null ? firstIndex : page.words.indexOf(_end!);
        final selection = firstIndex < 0 || endIndex < 0
            ? const <QuranWord>[]
            : page.words.sublist(
                math.min(firstIndex, endIndex),
                math.max(firstIndex, endIndex) + 1,
              );
        final selectedIds = selection.map((word) => word.id).toSet();
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final ratio = page.size.aspectRatio;
            final height = constraints.hasBoundedHeight
                ? constraints.maxHeight
                : width / ratio;
            final artWidth =
                widget.readerArtWidth ??
                (widget.fitWidth ? width : math.min(width, height * ratio));
            final artHeight = artWidth / ratio;
            final scale = artWidth / page.size.width;
            Rect scaled(Rect box) => Rect.fromLTRB(
              box.left * scale,
              box.top * scale,
              box.right * scale,
              box.bottom * scale,
            );
            final art = Stack(
              key: _printedArea,
              children: [
                Positioned.fill(
                  child: ColoredBox(color: context.colors.quranPage),
                ),
                for (final word in page.words)
                  if (selectedIds.contains(word.id) ||
                      word.id == widget.rangeStart ||
                      word.id == widget.rangeEnd ||
                      widget.highlights.containsKey(word.id) ||
                      widget.highlightedVerse == word.verse)
                    Positioned.fromRect(
                      key: ValueKey(('paint', word.id)),
                      rect: scaled(word.box).inflate(1),
                      child: IgnorePointer(
                        child: QuranWordOverlay(
                          key: ValueKey((word.id, widget.highlights[word.id])),
                          style: widget.highlights[word.id],
                          start: word.id == widget.rangeStart,
                          end: word.id == widget.rangeEnd,
                          selected:
                              widget.highlightedVerse == word.verse ||
                              selectedIds.contains(word.id),
                          animateOnMount: _newMarks.contains(word.id),
                          count: widget.markCounts[word.id] ?? 0,
                        ),
                      ),
                    ),
                // Keep every consonant and vowel sign above the marker pigment.
                Positioned.fill(
                  child: IgnorePointer(
                    child: PrintedArt(
                      page: page.number,
                      layout: widget.layout,
                      inkOnly: true,
                    ),
                  ),
                ),
                for (final word in page.words)
                  Positioned.fromRect(
                    key: ValueKey(('word', word.id)),
                    rect: scaled(hits[word.id]!),
                    child: Semantics(
                      label: labels.quranWordLabel(
                        word.text,
                        verseReference(labels, word.id),
                      ),
                      button: true,
                      child: Builder(
                        builder: (target) => GestureDetector(
                          supportedDevices: const {PointerDeviceKind.mouse},
                          dragStartBehavior: DragStartBehavior.down,
                          onPanStart: (e) =>
                              _startSelection(word, e.globalPosition),
                          onPanUpdate: (e) =>
                              _extendSelection(e.globalPosition, page, hits),
                          onPanEnd: (_) => _finishSelection(),
                          onPanCancel: () {
                            if (_dragging) _dismissMeaning();
                          },
                          child: GestureDetector(
                            key: ValueKey('quran-word-${word.id}'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () =>
                                _select(word, target, widget.onWordTap),
                            onLongPressStart: (e) =>
                                _startSelection(word, e.globalPosition),
                            onLongPressMoveUpdate: (e) =>
                                _extendSelection(e.globalPosition, page, hits),
                            onLongPressEnd: (_) {
                              if (_selected == _end &&
                                  widget.onWordLongPress != null) {
                                _dismissMeaning();
                                widget.onWordLongPress!(word.id);
                              } else {
                                _finishSelection();
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
            return Listener(
              onPointerSignal: (e) => _wheel(
                e,
                Size(width, height),
                Size(width, math.max(height, artHeight)),
              ),
              onPointerCancel: (_) {
                if (_dragging) _dismissMeaning();
              },
              child: SizedBox(
                width: width,
                height: height,
                child: Stack(
                  key: _viewport,
                  children: [
                    if (widget.readerArtWidth != null)
                      Positioned(
                        left: (width - artWidth) / 2 + widget.readerPanX,
                        top: 0,
                        width: artWidth,
                        height: artHeight,
                        child: art,
                      )
                    else
                      Positioned.fill(
                        child: InteractiveViewer(
                          transformationController: _transform,
                          scaleFactor: double.infinity,
                          minScale: 1,
                          maxScale: 5,
                          constrained: false,
                          onInteractionStart: (_) => _dismissMeaning(),
                          child: SizedBox(
                            width: width,
                            height: math.max(height, artHeight),
                            child: Center(
                              child: SizedBox(
                                width: artWidth,
                                height: artHeight,
                                child: art,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (!_dragging && selection.isNotEmpty)
                      Positioned.fill(
                        child: CustomSingleChildLayout(
                          delegate: _popupPosition(selection, scale),
                          child: TapRegion(
                            onTapOutside: (_) => _dismissMeaning(),
                            child: _actions
                                ? Material(
                                    color: context.colors.surface,
                                    elevation: 5,
                                    borderRadius: BorderRadius.circular(18),
                                    child: SingleChildScrollView(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (widget.onMarkSelection != null)
                                            ListTile(
                                              leading: const Icon(
                                                LucideIcons.penLine,
                                              ),
                                              title: Text(labels.lessonMistake),
                                              onTap: () {
                                                _dismissMeaning();
                                                widget.onMarkSelection!(
                                                  selectedIds.toList(),
                                                );
                                              },
                                            ),
                                          if (widget.onSetReadingRange != null)
                                            ListTile(
                                              leading: const Icon(
                                                LucideIcons.textSelect,
                                              ),
                                              title: Text(labels.lessonRange),
                                              onTap: () {
                                                _dismissMeaning();
                                                widget.onSetReadingRange!(
                                                  selection.first.id,
                                                  selection.last.id,
                                                );
                                              },
                                            ),
                                          ListTile(
                                            leading: const Icon(
                                              LucideIcons.languages,
                                            ),
                                            title: Text(
                                              labels.quranEnglishTranslation,
                                            ),
                                            onTap: () => setState(
                                              () => _actions = false,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : QuranWordMeaning(
                                    key: ValueKey((
                                      selection.first.id,
                                      selection.last.id,
                                    )),
                                    words: selection,
                                    layout: widget.layout,
                                    onClose: _dismissMeaning,
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _MeaningPosition extends SingleChildLayoutDelegate {
  const _MeaningPosition(this.anchor, this.selection, this.visible);
  final Offset anchor;
  final Rect selection, visible;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.max(0, math.min(320, visible.width - 16)),
        maxHeight: math.max(0, math.min(300, visible.height - 16)),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final area = visible.deflate(8);
    var left = anchor.dx - childSize.width / 2;
    var top = selection.top - childSize.height - 8;
    if (top < area.top) {
      if (selection.bottom + 8 + childSize.height <= area.bottom) {
        top = selection.bottom + 8;
      } else {
        top = anchor.dy + 8;
        if (selection.right + 8 + childSize.width <= area.right) {
          left = selection.right + 8;
        } else if (selection.left - 8 - childSize.width >= area.left) {
          left = selection.left - 8 - childSize.width;
        }
      }
    }
    return Offset(
      left
          .clamp(area.left, math.max(area.left, area.right - childSize.width))
          .toDouble(),
      top
          .clamp(area.top, math.max(area.top, area.bottom - childSize.height))
          .toDouble(),
    );
  }

  @override
  bool shouldRelayout(_MeaningPosition old) =>
      anchor != old.anchor ||
      selection != old.selection ||
      visible != old.visible;
}

class QuranWordMeaning extends StatefulWidget {
  const QuranWordMeaning({
    super.key,
    required this.words,
    this.layout = MushafLayout.madani15,
    required this.onClose,
  });
  final List<QuranWord> words;
  final MushafLayout layout;
  final VoidCallback onClose;

  @override
  State<QuranWordMeaning> createState() => _QuranWordMeaningState();
}

class _QuranWordMeaningState extends State<QuranWordMeaning> {
  late final source = _load();
  late bool fullVerses = widget.words.length > 1;

  Future<({Map meanings, Map verses})> _load() async {
    final pages = widget.words
        .map((w) => QuranData.pageOf(w.id, MushafLayout.madani15))
        .toSet();
    final data = await Future.wait([
      for (final p in pages)
        if (p > 0) FoundationPage.read(p),
    ]);
    return (
      meanings: {for (final r in data) ...?r['meanings'] as Map?},
      verses: {for (final r in data) ...?r['translations'] as Map?},
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.words;
    final labels = AppLocalizations.of(context)!;
    final colors = context.colors;
    final type = Theme.of(context).textTheme;
    final shape = BorderRadius.circular(19);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .16),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: colors.surface.withValues(alpha: .94),
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 6, 12),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            words.length == 1
                                ? words.first.text
                                : rangeReference(
                                    labels,
                                    words.first.id,
                                    words.last.id,
                                  ),
                            textDirection: words.length == 1
                                ? TextDirection.rtl
                                : null,
                            textAlign: TextAlign.start,
                            style: type.titleLarge?.copyWith(
                              fontSize: 26,
                              height: 1.7,
                            ),
                          ),
                        ),
                        if (words.length == 1)
                          IconButton(
                            tooltip: readerSelectLetters(context),
                            icon: const Icon(
                              LucideIcons.textCursorInput,
                              size: 18,
                            ),
                            onPressed: () => showWordLetters(
                              context,
                              words.single.text,
                              fontFamily:
                                  widget.layout == MushafLayout.indopak15
                                  ? QuranData.indopakFontFamily
                                  : null,
                            ),
                          ),
                        IconButton(
                          tooltip: labels.quranClose,
                          icon: const Icon(LucideIcons.x, size: 17),
                          onPressed: widget.onClose,
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final verses in [false, true])
                          ChoiceChip(
                            label: Text(
                              verses
                                  ? meaningLabels(context).verses
                                  : meaningLabels(context).words,
                            ),
                            selected: fullVerses == verses,
                            showCheckmark: false,
                            onSelected: (_) =>
                                setState(() => fullVerses = verses),
                          ),
                      ],
                    ),
                    FutureBuilder(
                      key: ValueKey((words.first.id, words.last.id)),
                      future: source,
                      builder: (context, snapshot) {
                        if (fullVerses) {
                          final verses = words
                              .map((word) => word.verse)
                              .toSet();
                          final remote = snapshot.data?.verses ?? const {};
                          final complete = verses.every(
                            (verse) => remote[verse] is String,
                          );
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final verse in verses) ...[
                                Text(
                                  labels.quranVerseLabel(verse),
                                  style: type.labelMedium,
                                ),
                                Text(
                                  complete
                                      ? remote[verse] as String
                                      : QuranData.translationForVerse(verse),
                                  textDirection: TextDirection.ltr,
                                  style: type.bodyLarge?.copyWith(
                                    fontSize: 18,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                              Text(
                                complete
                                    ? 'Quran Foundation · Saheeh International'
                                    : labels.quranTranslationCredit,
                                style: type.labelSmall,
                              ),
                            ],
                          );
                        }
                        if (!snapshot.hasData) {
                          return const LinearProgressIndicator(minHeight: 2);
                        }
                        final meanings = snapshot.requireData.meanings;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (words.every(
                              (word) => meanings[word.id] is! String,
                            ))
                              Text(
                                labels.quranMeaningUnavailable,
                                style: type.bodyLarge,
                              )
                            else ...[
                              for (final word in words)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (words.length > 1)
                                        Text(
                                          word.text,
                                          textDirection: TextDirection.rtl,
                                          style: type.titleLarge,
                                        ),
                                      Text(
                                        meanings[word.id] as String? ??
                                            labels.quranMeaningUnavailable,
                                        style: type.bodyLarge?.copyWith(
                                          fontSize: 18,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              Text('Quran Foundation', style: type.labelSmall),
                            ],
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Accents and flourishes can overlap a neighbouring word. Divide each printed
/// line between adjacent words so each word gets its own unambiguous tap area.
Map<String, Rect> _wordHitAreas(List<QuranWord> words) {
  final lines = <int, List<QuranWord>>{};
  for (final word in words) {
    lines.putIfAbsent(word.line, () => []).add(word);
  }
  final ordered = lines.values.toList();
  final rows = [
    for (final line in ordered)
      line.map((w) => w.box).reduce((a, b) => a.expandToInclude(b)),
  ];
  final areas = <String, Rect>{};
  for (var row = 0; row < rows.length; row++) {
    final line = ordered[row];
    final bounds = rows[row];
    final top = row == 0
        ? bounds.top - 2
        : (bounds.top + rows[row - 1].bottom) / 2;
    final bottom = row + 1 == rows.length
        ? bounds.bottom + 2
        : (bounds.bottom + rows[row + 1].top) / 2;
    for (var i = 0; i < line.length; i++) {
      final word = line[i];
      final right = i == 0
          ? word.box.right + 2
          : (word.box.right + line[i - 1].box.left) / 2;
      final left = i + 1 == line.length
          ? word.box.left - 2
          : (word.box.left + line[i + 1].box.right) / 2;
      areas[word.id] = Rect.fromLTRB(left, top, right, bottom);
    }
  }
  return areas;
}
