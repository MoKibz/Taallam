import 'package:flutter/material.dart';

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
  });
  final int page;
  final MushafLayout layout;
  final Map<String, WordHighlight> highlights;
  final bool hidden;
  final ValueChanged<String>? onWordTap, onWordLongPress;
  final String? highlightedVerse;

  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  Future<PrintedPage>? _page;

  @override
  void didUpdateWidget(QuranPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) _page = null;
  }

  void _meaning(QuranWord word) {
    final labels = AppLocalizations.of(context)!;
    final content = FoundationPage.read(widget.page);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(word.text, textDirection: TextDirection.rtl),
        content: FutureBuilder<Map>(
          future: content,
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const LinearProgressIndicator();
            final meaning = snapshot.data?['meanings']?[word.id];
            return Text(
              meaning is String
                  ? '$meaning\n\nQuran Foundation'
                  : labels.quranMeaningUnavailable,
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(labels.quranClose),
          ),
        ],
      ),
    );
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
        return Center(
          child: AspectRatio(
            aspectRatio: page.size.aspectRatio,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scale = constraints.maxWidth / page.size.width;
                Rect scaled(Rect box) => Rect.fromLTRB(
                  box.left * scale,
                  box.top * scale,
                  box.right * scale,
                  box.bottom * scale,
                );
                return Stack(
                  children: [
                    Positioned.fill(child: PrintedArt(page: page.number)),
                    for (final word in page.words)
                      if (widget.highlights.containsKey(word.id) ||
                          widget.highlightedVerse == word.verse)
                        Positioned.fromRect(
                          rect: scaled(word.box).inflate(1),
                          child: IgnorePointer(
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey((
                                word.id,
                                widget.highlights[word.id],
                              )),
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
                          child: GestureDetector(
                            key: ValueKey('quran-word-${word.id}'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => widget.onWordTap == null
                                ? _meaning(word)
                                : widget.onWordTap!(word.id),
                            onLongPress: () => widget.onWordLongPress == null
                                ? _meaning(word)
                                : widget.onWordLongPress!(word.id),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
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
