import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';

part 'indopak_page.dart';

class QuranWord {
  const QuranWord(this.id, this.text, this.line, this.box);
  final String id, text;
  final int line;

  /// Word ink bounds in source viewBox coordinates.
  final Rect box;

  String get verse => id.substring(0, id.lastIndexOf(':'));
}

class PrintedPage {
  const PrintedPage(
    this.number,
    this.size,
    this.words, {
    this.indopakLines = const [],
  });
  final List<IndopakLine> indopakLines;
  MushafLayout get layout =>
      indopakLines.isEmpty ? MushafLayout.madani15 : MushafLayout.indopak15;
  final int number;
  final Size size;
  final List<QuranWord> words;
}

class QuranSurah {
  const QuranSurah(this.number, this.name, this.firstPage);
  final int number, firstPage;
  final String name;
}

const _plainLetters = {
  'ā': 'a',
  'Ā': 'A',
  'á': 'a',
  'Á': 'A',
  'ī': 'i',
  'Ī': 'I',
  'ū': 'u',
  'Ū': 'U',
  'ĥ': 'h',
  'Ĥ': 'H',
  'ţ': 't',
  'Ţ': 'T',
  'ş': 's',
  'Ş': 'S',
  'đ': 'd',
  'Đ': 'D',
};

/// Plain Latin display form of a transliterated surah name from the index,
/// e.g. "Al-Fātiĥah" becomes "Al-Fatihah". This is a Latin label only; the
/// Arabic page text is never touched. Word-initial hamza and ʿayn marks are
/// dropped, inner ones become an apostrophe, and a doubled final "aá" is one
/// "a" ("Ađ-Đuĥaá" becomes "Ad-Duha").
String plainSurahName(String name) {
  final text = name
      .replaceAll('aá', 'a')
      .split('')
      .map((c) => _plainLetters[c] ?? c)
      .join()
      .replaceAll('`', "'");
  return text.replaceAllMapped(RegExp(r"(^|[ -])'+"), (m) => m[1]!);
}

class QuranData {
  static const indopakFontFamily = _indopakFont;
  static const _directory = 'assets/quran';
  static Future<void>? _loading;
  static Map<String, dynamic> _ayahs = {};
  static Map<String, dynamic> _verses = {};
  static List<int> _pages = [];
  static List<QuranSurah> _surahs = [];
  static final _pageCache = <int, PrintedPage>{};

  /// Initialise once before using the synchronous edition lookups.
  static Future<void> load() {
    if (_pages.isNotEmpty) return SynchronousFuture<void>(null);
    return _loading ??= _load().onError((error, stack) {
      _loading = null;
      Error.throwWithStackTrace(error!, stack);
    });
  }

  static Future<void> _load() async {
    final files = await Future.wait([
      rootBundle.loadString('$_directory/index.json'),
      rootBundle.loadString('$_directory/verses.json'),
      rootBundle.loadString('$_directory/indopak-index.json'),
    ]);
    final index = jsonDecode(files.first) as Map<String, dynamic>;
    _ayahs = index['ayahs'] as Map<String, dynamic>;
    _verses = jsonDecode(files[1]) as Map<String, dynamic>;
    final alternate = jsonDecode(files[2]) as Map<String, dynamic>;
    _indopakAyahs = alternate['ayahs'] as Map<String, dynamic>;
    _indopakPages = List<int>.generate(
      alternate['pages'] as int,
      (i) => i + 1,
      growable: false,
    );
    _pages = List<int>.unmodifiable(index['availablePages'] as List);
    _surahs = List.unmodifiable(
      (index['surahs'] as List).map(
        (s) => QuranSurah(
          s[0] as int,
          plainSurahName(s[1] as String),
          s[2] as int,
        ),
      ),
    );
    final starts = alternate['surahPages'] as List;
    _indopakSurahs = List.unmodifiable(
      _surahs.map(
        (s) => QuranSurah(s.number, s.name, starts[s.number - 1] as int),
      ),
    );
  }

  static List<int> _indopakPages = [];
  static Map<String, dynamic> _indopakAyahs = {};
  static List<QuranSurah> _indopakSurahs = [];
  static List<int> availablePagesFor(MushafLayout layout) => switch (layout) {
    MushafLayout.madani15 => _pages,
    MushafLayout.indopak15 => _indopakPages,
    MushafLayout.indopak13 => const [],
  };
  static List<QuranSurah> surahsFor(MushafLayout layout) => switch (layout) {
    MushafLayout.madani15 => _surahs,
    MushafLayout.indopak15 => _indopakSurahs,
    MushafLayout.indopak13 => const [],
  };
  static double pageAspectRatio(int page, MushafLayout layout) =>
      layout == MushafLayout.indopak15 ? _indopakSize.aspectRatio : 345 / 550;

  static List<int> get availablePages => _pages;
  static List<QuranSurah> get surahs => _surahs;
  static String imageAsset(int page) => '$_directory/pages/$page.webp';

  static ({String verse, int word})? _parse(String wordId) {
    final split = wordId.lastIndexOf(':');
    if (split < 1) return null;
    final number = int.tryParse(wordId.substring(split + 1));
    if (number == null || number < 1 || !wordId.endsWith(':$number')) {
      return null;
    }
    return (verse: wordId.substring(0, split), word: number);
  }

  /// Returns the printed page, even if that page is outside the installed selection.
  /// Zero denotes an unknown word or unavailable layout.
  static int pageOf(String wordId, MushafLayout layout) {
    if (layout == MushafLayout.indopak13) return 0;
    final key = _parse(wordId);
    if (key == null) return 0;
    final segments =
        (layout == MushafLayout.indopak15 ? _indopakAyahs : _ayahs)[key.verse]
            as List?;
    if (segments == null) return 0;
    for (final segment in segments) {
      if (key.word <= (segment[1] as int)) return segment[0] as int;
    }
    return 0;
  }

  /// No verified, independently redistributable English word glosses are installed.
  static String meaningOf(String wordId) => '';
  static String translationOf(int surah, int ayah) =>
      _verses['$surah:$ayah'] as String? ?? '';
  static String translationForVerse(String reference) =>
      _verses[reference] as String? ?? '';

  /// Inclusive reading order; unknown or reversed boundaries return an empty list.
  static List<String> wordsInRange(String from, String to) {
    if (pageOf(from, MushafLayout.madani15) == 0 ||
        pageOf(to, MushafLayout.madani15) == 0) {
      return [];
    }
    final start = _parse(from)!;
    final end = _parse(to)!;
    final words = <String>[];
    var inRange = false;
    for (final entry in _ayahs.entries) {
      final verse = entry.key;
      if (verse == start.verse) inRange = true;
      if (inRange) {
        final lastWord = verse == end.verse
            ? end.word
            : (entry.value as List).last[1] as int;
        final firstWord = verse == start.verse ? start.word : 1;
        for (var word = firstWord; word <= lastWord; word++) {
          words.add('$verse:$word');
        }
      }
      if (verse == end.verse) return words;
    }
    return [];
  }

  /// The original licensed Indo-Pak word strings, without shaping page artwork.
  static Future<Map<String, String>> indopakTextOnPage(int number) async => {
    for (final row in await _indopakRows(number))
      for (final span in row[1] as List)
        span[0] as String: (row[0] as String).substring(
          span[1] as int,
          span[2] as int,
        ),
  };

  static Future<PrintedPage> page(
    int number, [
    MushafLayout layout = MushafLayout.madani15,
  ]) {
    if (layout == MushafLayout.indopak15) return _indopakPage(number);
    if (layout != MushafLayout.madani15) {
      return Future.error(UnsupportedError(layout.name));
    }
    final cached = _pageCache[number];
    if (cached != null) return SynchronousFuture(cached);
    return _loadPage(number);
  }

  static Future<PrintedPage> _loadPage(int number) async {
    await load();
    if (!_pages.contains(number)) throw RangeError.value(number, 'page');
    final data = jsonDecode(
      await rootBundle.loadString('$_directory/pages/$number.json'),
    );
    final box = (data['viewBox'] as String)
        .split(' ')
        .map(double.parse)
        .toList();
    final words = (data['words'] as List).map(
      (row) => QuranWord(
        row[0] as String,
        row[1] as String,
        row[2] as int,
        Rect.fromLTRB(
          (row[3] as num).toDouble(),
          (row[4] as num).toDouble(),
          (row[5] as num).toDouble(),
          (row[6] as num).toDouble(),
        ),
      ),
    );
    return _pageCache[number] = PrintedPage(
      number,
      Size(box[2], box[3]),
      List.unmodifiable(words),
    );
  }
}
