import '../l10n/app_localizations.dart';
import 'quran_data.dart';

/// Readable references for word IDs (`surah:ayah:word`). Word IDs are the
/// stored key for marks and ranges; people only ever see these labels.
/// Surah names come from the licensed edition index (`QuranData.load()`);
/// before it loads, a surah shows as its number ("Surah 86").

({int surah, int ayah})? _verseOf(String wordId) {
  final parts = wordId.split(':');
  if (parts.length != 3) return null;
  final surah = int.tryParse(parts[0]), ayah = int.tryParse(parts[1]);
  if (surah == null || ayah == null) return null;
  return (surah: surah, ayah: ayah);
}

/// Plain surah name, e.g. "At-Tariq".
String surahName(AppLocalizations l, int number) =>
    QuranData.surahs.where((s) => s.number == number).firstOrNull?.name ??
    l.familySurah(number);

/// Surah name of a word ID, e.g. "At-Tariq" for `86:4:6`.
String surahOf(AppLocalizations l, String wordId) {
  final verse = _verseOf(wordId);
  return verse == null ? '' : surahName(l, verse.surah);
}

/// The ayah a word sits in, e.g. "At-Tariq, ayah 4" for `86:4:6`.
String verseReference(AppLocalizations l, String wordId) {
  final verse = _verseOf(wordId);
  if (verse == null) return '';
  return l.familyVerse(surahName(l, verse.surah), '${verse.ayah}');
}

/// A passage between two word IDs: "At-Tariq, ayah 4",
/// "At-Tariq, ayahs 1–17" or, across surahs, "Al-A'la 1 – Al-Ghashiyah 5".
String rangeReference(AppLocalizations l, String from, String to) {
  final first = _verseOf(from), last = _verseOf(to);
  if (first == null) return last == null ? '' : verseReference(l, to);
  if (last == null) return verseReference(l, from);
  final surah = surahName(l, first.surah);
  if (first.surah != last.surah) {
    return l.rangeAcrossSurahs(
      surah,
      '${first.ayah}',
      surahName(l, last.surah),
      '${last.ayah}',
    );
  }
  return first.ayah == last.ayah
      ? l.familyVerse(surah, '${first.ayah}')
      : l.familyVerses(surah, '${first.ayah}', '${last.ayah}');
}

/// A passage split for a large title and a smaller line, e.g.
/// ("At-Tariq", "Ayahs 1–17") or ("Al-A'la to Al-Ghashiyah",
/// "Al-A'la 1 – Al-Ghashiyah 5").
(String, String) passageParts(AppLocalizations l, String from, String to) {
  final first = _verseOf(from), last = _verseOf(to);
  if (first == null || last == null) return (rangeReference(l, from, to), '');
  final surah = surahName(l, first.surah);
  if (first.surah != last.surah) {
    return (
      l.familyPassages(surah, surahName(l, last.surah)),
      rangeReference(l, from, to),
    );
  }
  return (
    surah,
    first.ayah == last.ayah
        ? l.homeAyahs('${first.ayah}')
        : l.homeAyahRange('${first.ayah}–${last.ayah}'),
  );
}
