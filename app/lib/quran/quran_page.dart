import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import 'printed_art.dart';
import 'foundation_page.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import 'quran_data.dart';
import 'references.dart';
export '../models/models.dart' show MushafLayout;
export 'quran_data.dart' show QuranData, QuranSurah, QuranWord, PrintedPage;

enum WordHighlight { start, end, mistake, repeated }

class QuranPage extends StatefulWidget {
  const QuranPage({
    super.key,
    required this.page,
    required this.layout,
    this.highlights = const {},
    this.hidden = false,
    this.onWordTap,
    this.onWordLongPress,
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
  final bool hidden;
  final ValueChanged<String>? onWordTap, onWordLongPress;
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
  QuranWord? _selected;
  Offset _anchor = Offset.zero;
  bool _zoomed = false;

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
    if (oldWidget.page != widget.page || oldWidget.hidden != widget.hidden) {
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
  void dispose() {
    _transform.dispose();
    super.dispose();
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
      _selected = _selected?.id == word.id ? null : word;
    });
  }

  void _dismissMeaning() {
    if (_selected != null) setState(() => _selected = null);
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    if (widget.hidden) return Center(child: Text(labels.quranTextHidden));
    if (widget.layout != MushafLayout.madani15) {
      return Center(child: Text(labels.quranLayoutUnavailable));
    }
    return FutureBuilder<PrintedPage>(
      future: _page ??= QuranData.page(widget.page),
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
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final ratio = page.size.aspectRatio;
            final height = constraints.hasBoundedHeight
                ? constraints.maxHeight
                : width / ratio;
            final artWidth = widget.readerArtWidth ?? (widget.fitWidth ? width : math.min(width, height * ratio));
            final artHeight = artWidth / ratio;
            final scale = artWidth / page.size.width;
            Rect scaled(Rect box) => Rect.fromLTRB(
              box.left * scale,
              box.top * scale,
              box.right * scale,
              box.bottom * scale,
            );
            final art = Stack(
              children: [
                Positioned.fill(child: PrintedArt(page: page.number)),
                for (final word in page.words)
                  if (widget.highlights.containsKey(word.id) ||
                      widget.highlightedVerse == word.verse)
                    Positioned.fromRect(
                      rect: scaled(word.box).inflate(1),
                      child: IgnorePointer(
                        child: TweenAnimationBuilder<double>(
                          key: ValueKey((word.id, widget.highlights[word.id])),
                          tween: Tween(begin: 0, end: 1),
                          duration: MadrasaMotion.mark,
                          curve: MadrasaMotion.enterCurve,
                          builder: (context, value, child) =>
                              Opacity(opacity: value, child: child),
                          child: DecoratedBox(
                            decoration: _highlight(
                              context,
                              widget.highlights[word.id],
                            ),
                          ),
                        ),
                      ),
                    ),
                for (final word in page.words)
                  Positioned.fromRect(
                    rect: scaled(hits[word.id]!),
                    child: Semantics(
                      label: labels.quranWordLabel(
                        word.text,
                        verseReference(labels, word.id),
                      ),
                      button: true,
                      child: Builder(
                        builder: (target) => GestureDetector(
                          key: ValueKey('quran-word-${word.id}'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _select(word, target, widget.onWordTap),
                          onLongPress: () =>
                              _select(word, target, widget.onWordLongPress),
                        ),
                      ),
                    ),
                  ),
              ],
            );
            return SizedBox(
              width: width,
              height: height,
              child: Stack(
                key: _viewport,
                children: [
                  if (widget.readerArtWidth != null)
                    Positioned(
                      left: (width - artWidth) / 2 + widget.readerPanX,
                      top: 0,
                      width: artWidth, height: artHeight, child: art,
                    )
                  else
                  Positioned.fill(
                    child: InteractiveViewer(
                      transformationController: _transform,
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
                  if (_selected case final word?)
                    Positioned.fill(
                      child: CustomSingleChildLayout(
                        delegate: _MeaningPosition(_anchor),
                        child: TapRegion(
                          onTapOutside: (_) => _dismissMeaning(),
                          child: _WordMeaning(
                            word: word,
                            page: page.number,
                            onClose: _dismissMeaning,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _MeaningPosition extends SingleChildLayoutDelegate {
  const _MeaningPosition(this.anchor);
  final Offset anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.max(0, math.min(320, constraints.maxWidth - 16)),
        maxHeight: math.max(0, constraints.maxHeight - 16),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final above = anchor.dy - childSize.height - 20;
    final top = above >= 8 ? above : anchor.dy + 20;
    return Offset(
      (anchor.dx - childSize.width / 2)
          .clamp(8, math.max(8, size.width - childSize.width - 8))
          .toDouble(),
      top.clamp(8, math.max(8, size.height - childSize.height - 8)).toDouble(),
    );
  }

  @override
  bool shouldRelayout(_MeaningPosition oldDelegate) =>
      anchor != oldDelegate.anchor;
}

class _WordMeaning extends StatelessWidget {
  const _WordMeaning({
    required this.word,
    required this.page,
    required this.onClose,
  });
  final QuranWord word;
  final int page;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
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
                            word.text,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.start,
                            style: type.titleLarge?.copyWith(
                              fontSize: 26,
                              height: 1.7,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: labels.quranClose,
                          icon: const Icon(LucideIcons.x, size: 17),
                          onPressed: onClose,
                        ),
                      ],
                    ),
                    FutureBuilder<Map>(
                      key: ValueKey(word.id),
                      future: FoundationPage.read(page),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const LinearProgressIndicator(minHeight: 2);
                        }
                        final meaning = snapshot.data?['meanings']?[word.id];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              meaning is String
                                  ? meaning
                                  : labels.quranMeaningUnavailable,
                              style: type.bodyLarge?.copyWith(
                                fontSize: 18,
                                height: 1.4,
                              ),
                            ),
                            if (meaning is String)
                              Text('Quran Foundation', style: type.labelSmall),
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

BoxDecoration _highlight(BuildContext context, WordHighlight? style) {
  final c = context.colors;
  // Range edges are thin bars, so only mistakes are boxed. The printed page
  // is always right-to-left: the range starts on the right edge of its first
  // word and ends on the left edge of its last word.
  if (style == WordHighlight.start) {
    return BoxDecoration(
      border: Border(right: BorderSide(color: c.accent, width: 2.5)),
    );
  }
  if (style == WordHighlight.end) {
    return BoxDecoration(
      border: Border(left: BorderSide(color: c.second, width: 2.5)),
    );
  }
  final isMark =
      style == WordHighlight.mistake || style == WordHighlight.repeated;
  final color = isMark ? c.mark : c.accent;
  return BoxDecoration(
    color: isMark ? null : color.withValues(alpha: .08),
    border: Border.all(
      color: color,
      width: style == WordHighlight.repeated ? 3 : 1.8,
    ),
    borderRadius: BorderRadius.circular(MadrasaRadius.small),
  );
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
