import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/reader_display_strings.dart';
import '../quran/quran_page.dart';
import '../quran/reflow_quran_page.dart';

/// Presentation is local. The room's page, word IDs, marks and hiding rules
/// are identical for participants using different text sizes or layouts.
class LessonReadingPage extends StatefulWidget {
  const LessonReadingPage({
    super.key,
    required this.page,
    required this.layout,
    required this.hidden,
    required this.highlights,
    this.rangeStart,
    this.rangeEnd,
    this.markCounts = const {},
    required this.onZoomChanged,
    this.onWordTap,
    this.onMarkSelection,
    this.onSetReadingRange,
    this.initialWord,
  });
  final int page;
  final MushafLayout layout;
  final bool hidden;
  final Map<String, WordHighlight> highlights;
  final String? rangeStart, rangeEnd;
  final Map<String, int> markCounts;
  final ValueChanged<bool> onZoomChanged;
  final ValueChanged<String>? onWordTap;
  final ValueChanged<List<String>>? onMarkSelection;
  final void Function(String, String)? onSetReadingRange;
  final String? initialWord;

  @override
  State<LessonReadingPage> createState() => _LessonReadingPageState();
}

class _LessonReadingPageState extends State<LessonReadingPage> {
  bool flowing = false;
  double scale = 1;

  void resize(double value) => setState(() => scale = value.clamp(.75, 3.0));

  @override
  Widget build(BuildContext context) {
    final labels = ReaderDisplayStrings.of(context);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (flowing) ...[
              IconButton(
                tooltip: labels.smaller,
                onPressed: scale > .75 ? () => resize(scale - .25) : null,
                icon: const Icon(LucideIcons.zoomOut),
              ),
              Text('${(scale * 100).round()}%'),
              IconButton(
                tooltip: labels.larger,
                onPressed: scale < 3 ? () => resize(scale + .25) : null,
                icon: const Icon(LucideIcons.zoomIn),
              ),
            ],
            IconButton(
              tooltip: flowing ? labels.printed : labels.flowing,
              icon: Icon(flowing ? LucideIcons.bookOpen : LucideIcons.wrapText),
              onPressed: () {
                widget.onZoomChanged(false);
                setState(() => flowing = !flowing);
              },
            ),
          ],
        ),
        Expanded(
          child: flowing
              ? ReflowQuranPage(
                  page: widget.page,
                  layout: widget.layout,
                  initialWord: widget.initialWord,
                  fontScale: scale,
                  onFontScaleChanged: resize,
                  highlights: widget.highlights,
                  rangeStart: widget.rangeStart,
                  rangeEnd: widget.rangeEnd,
                  markCounts: widget.markCounts,
                  hidden: widget.hidden,
                  onWordTap: widget.onWordTap,
                  onMarkSelection: widget.onMarkSelection,
                  onSetReadingRange: widget.onSetReadingRange,
                )
              : QuranPage(
                  page: widget.page,
                  layout: widget.layout,
                  highlights: widget.highlights,
                  rangeStart: widget.rangeStart,
                  rangeEnd: widget.rangeEnd,
                  markCounts: widget.markCounts,
                  hidden: widget.hidden,
                  onWordTap: widget.onWordTap,
                  onZoomChanged: widget.onZoomChanged,
                  onMarkSelection: widget.onMarkSelection,
                  onSetReadingRange: widget.onSetReadingRange,
                ),
        ),
      ],
    );
  }
}
