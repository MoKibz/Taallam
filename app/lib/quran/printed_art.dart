import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import 'quran_data.dart';

/// Tint the supplied page raster between its paper and ink endpoints.
class PrintedArt extends StatelessWidget {
  const PrintedArt({
    super.key,
    required this.page,
    this.background,
    this.inkOnly = false,
    this.layout = MushafLayout.madani15,
  });
  final MushafLayout layout;
  final int page;
  final Color? background;
  final bool inkOnly;

  @override
  Widget build(BuildContext context) {
    final ink = context.colors.ink;
    final paper = background ?? context.colors.quranPage;
    if (layout == MushafLayout.indopak15) {
      return ColoredBox(
        color: inkOnly ? Colors.transparent : paper,
        child: FutureBuilder<PrintedPage>(
          future: QuranData.page(page, layout),
          builder: (context, snapshot) => snapshot.hasData
              ? _IndopakInk(page: snapshot.requireData)
              : const SizedBox.expand(),
        ),
      );
    }
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(
        inkOnly
            ? [
                0,
                0,
                0,
                0,
                ink.r * 255,
                0,
                0,
                0,
                0,
                ink.g * 255,
                0,
                0,
                0,
                0,
                ink.b * 255,
                -1,
                0,
                0,
                1,
                0,
              ]
            : [
                paper.r - ink.r,
                0,
                0,
                0,
                ink.r * 255,
                0,
                paper.g - ink.g,
                0,
                0,
                ink.g * 255,
                0,
                0,
                paper.b - ink.b,
                0,
                ink.b * 255,
                0,
                0,
                0,
                1,
                0,
              ],
      ),
      child: Image.asset(
        QuranData.imageAsset(page),
        fit: BoxFit.fill,
        excludeFromSemantics: true,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

/// The clip uses precisely the same source viewBox as the reader's hit areas.
class PrintedWord extends StatelessWidget {
  const PrintedWord({super.key, required this.page, required this.word});
  final PrintedPage page;
  final QuranWord word;

  @override
  Widget build(BuildContext context) {
    final bounds = word.box.inflate(1).intersect(Offset.zero & page.size);
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: bounds.width,
        height: bounds.height,
        child: ClipRect(
          child: Stack(
            children: [
              Positioned(
                left: -bounds.left,
                top: -bounds.top,
                width: page.size.width,
                height: page.size.height,
                child: page.layout == MushafLayout.indopak15
                    ? _IndopakInk(page: page, lineIndex: word.line - 1)
                    : _InkOnly(page: page.number),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Draw only the ink of a page raster, in the theme ink colour, with the
/// paper fully transparent so a cropped word sits on any surface behind it.
class _InkOnly extends StatelessWidget {
  const _InkOnly({required this.page});
  final int page;

  // Page rasters are dark ink (about 32 of 255) on white; lift that ink to
  // full opacity so words keep their weight.
  static const _gain = 255 / 223;

  @override
  Widget build(BuildContext context) {
    final ink = context.colors.ink;
    const r = -.2126 * _gain, g = -.7152 * _gain, b = -.0722 * _gain;
    return ColorFiltered(
      colorFilter: ColorFilter.matrix([
        0, 0, 0, 0, ink.r * 255, //
        0, 0, 0, 0, ink.g * 255, //
        0, 0, 0, 0, ink.b * 255, //
        r, g, b, 0, 255 * _gain,
      ]),
      child: Image.asset(
        QuranData.imageAsset(page),
        fit: BoxFit.fill,
        excludeFromSemantics: true,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

class _IndopakInk extends StatelessWidget {
  const _IndopakInk({required this.page, this.lineIndex});
  final int? lineIndex;
  final PrintedPage page;
  @override
  Widget build(BuildContext context) => ColorFiltered(
    colorFilter: ColorFilter.mode(context.colors.ink, BlendMode.srcIn),
    child: CustomPaint(
      size: Size.infinite,
      painter: _IndopakPainter(page, lineIndex),
    ),
  );
}

class _IndopakPainter extends CustomPainter {
  const _IndopakPainter(this.page, this.lineIndex);
  final int? lineIndex;
  final PrintedPage page;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final fitted = applyBoxFit(BoxFit.contain, page.size, size).destination;
    canvas.translate(
      (size.width - fitted.width) / 2,
      (size.height - fitted.height) / 2,
    );
    canvas.scale(fitted.width / page.size.width);
    final selectedLine = lineIndex;
    if (selectedLine == null) {
      for (final line in page.indopakLines) {
        line.paint(canvas);
      }
    } else {
      page.indopakLines[selectedLine].paint(canvas);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IndopakPainter oldDelegate) =>
      oldDelegate.page != page || oldDelegate.lineIndex != lineIndex;
}
