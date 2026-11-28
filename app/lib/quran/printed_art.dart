import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'quran_data.dart';

/// Tint the supplied page raster between its paper and ink endpoints.
class PrintedArt extends StatelessWidget {
  const PrintedArt({super.key, required this.page, this.background});
  final int page;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final ink = context.colors.ink;
    final paper = background ?? context.colors.quranPage;
    return ColorFiltered(
      colorFilter: ColorFilter.matrix([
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
                child: PrintedArt(
                  page: page.number,
                  background: context.colors.surface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
