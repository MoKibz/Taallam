part of 'quran_data.dart';

// Publisher viewport 255 × 410, page width 17,000 units, line advance
// 1,800 units, side margins 400 units, font size = width / 16.4.
const _indopakSize = ui.Size(1000, 1000 * 410 / 255);
const _printedFontSize = 1000 / 16.4;
const _indopakFont = 'MadrasaIndopakPrint';
Future<void>? _loadedFont;
final _indopakCache = <int, Future<PrintedPage>>{};
final _chunks = <int, Future<List>>{};

/// Geometry and painting share the same shaped line, including connected letters.
class IndopakLine {
  const IndopakLine(this.paragraph, this.origin, this.scale);
  final ui.Paragraph paragraph;
  final ui.Offset origin;
  final double scale;

  void paint(ui.Canvas canvas) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    canvas.drawParagraph(paragraph, ui.Offset.zero);
    canvas.restore();
  }

  ui.Rect bounds(int start, int end) {
    final boxes = paragraph.getBoxesForRange(start, end);
    if (boxes.isEmpty) throw StateError('Missing printed word bounds');
    final union = boxes
        .map((box) => box.toRect())
        .reduce((a, b) => a.expandToInclude(b));
    return ui.Rect.fromLTRB(
      origin.dx + union.left * scale,
      origin.dy + union.top * scale,
      origin.dx + union.right * scale,
      origin.dy + union.bottom * scale,
    );
  }
}

Future<PrintedPage> _indopakPage(int number) {
  if (number < 1 || number > 610) {
    return Future.error(RangeError.value(number, 'page'));
  }
  final existing = _indopakCache[number];
  if (existing != null) return existing;
  if (_indopakCache.length >= 8) _indopakCache.remove(_indopakCache.keys.first);
  return _indopakCache[number] = _shapeIndopakPage(number).onError((
    error,
    stack,
  ) {
    _indopakCache.remove(number);
    Error.throwWithStackTrace(error!, stack);
  });
}

Future<List<dynamic>> _indopakRows(int number) async {
  if (number < 1 || number > 610) {
    throw RangeError.value(number, 'page');
  }
  final group = (number - 1) ~/ 20 + 1;
  if (!_chunks.containsKey(group) && _chunks.length >= 3) {
    _chunks.remove(_chunks.keys.first);
  }
  final groupData = await (_chunks[group] ??= rootBundle
      .loadString('assets/quran/indopak/$group.json', cache: false)
      .then((raw) => jsonDecode(raw) as List)
      .onError((error, stack) {
        _chunks.remove(group);
        Error.throwWithStackTrace(error!, stack);
      }));
  return groupData[(number - 1) % 20] as List;
}

Future<PrintedPage> _shapeIndopakPage(int number) async {
  _loadedFont ??=
      (FontLoader(_indopakFont)
            ..addFont(rootBundle.load('assets/fonts/DigitalKhattIndoPak.ttf')))
          .load()
          .onError((error, stack) {
            _loadedFont = null;
            Error.throwWithStackTrace(error!, stack);
          });
  await _loadedFont;
  final rows = await _indopakRows(number);
  final runs = <IndopakLine>[];
  final words = <QuranWord>[];
  const rowHeight = 1000 * 1800 / 17000;
  final top = (_indopakSize.height - rows.length * rowHeight) / 2;
  for (var index = 0; index < rows.length; index++) {
    final row = rows[index] as List;
    final text = row[0] as String;
    final spans = row[1] as List;
    final paragraphStyle = ui.ParagraphStyle(
      textDirection: ui.TextDirection.rtl,
      textAlign: ui.TextAlign.left,
      fontFamily: _indopakFont,
      fontSize: _printedFontSize,
    );
    final builder = ui.ParagraphBuilder(paragraphStyle)
      ..pushStyle(
        ui.TextStyle(
          fontFamily: _indopakFont,
          fontSize: _printedFontSize,
          color: const ui.Color(0xff000000),
        ),
      )
      ..addText(text);
    final paragraph = builder.build()
      ..layout(const ui.ParagraphConstraints(width: 4096));
    final naturalWidth = paragraph.longestLine;
    final ratio = row[2] as num;
    final targetWidth = 1000 * (1 - 2 * 400 / 17000) * ratio;
    // The source specifies line breaks and a maximum line width. Fit long
    // lines uniformly; a short line keeps the font's natural proportions.
    final scale = math.min(1.0, targetWidth / naturalWidth);
    final origin = ui.Offset(
      (_indopakSize.width - naturalWidth * scale) / 2,
      top + index * rowHeight + (rowHeight - paragraph.height * scale) / 2,
    );
    final line = IndopakLine(paragraph, origin, scale);
    runs.add(line);
    for (final span in spans) {
      final start = span[1] as int;
      final end = span[2] as int;
      words.add(
        QuranWord(
          span[0] as String,
          text.substring(start, end),
          index + 1,
          line.bounds(start, end).intersect(ui.Offset.zero & _indopakSize),
        ),
      );
    }
  }
  return PrintedPage(
    number,
    _indopakSize,
    List.unmodifiable(words),
    indopakLines: List.unmodifiable(runs),
  );
}
