import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/quran/quran_data.dart';
import 'package:madrasa_platform/quran/references.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final l = lookupAppLocalizations(const Locale('en'));
  setUpAll(QuranData.load);

  test('a single word reads as its surah and ayah', () {
    expect(verseReference(l, '86:4:6'), 'At-Tariq, ayah 4');
    expect(surahOf(l, '86:4:6'), 'At-Tariq');
  });

  test('a range within one surah names the ayahs', () {
    expect(rangeReference(l, '86:1:1', '86:17:4'), 'At-Tariq, ayahs 1–17');
    expect(passageParts(l, '86:1:1', '86:17:4'), ('At-Tariq', 'Ayahs 1–17'));
  });

  test('a range inside one ayah names that ayah once', () {
    expect(rangeReference(l, '86:4:1', '86:4:6'), 'At-Tariq, ayah 4');
    expect(passageParts(l, '86:4:1', '86:4:6'), ('At-Tariq', 'Ayah 4'));
  });

  test('a range across surahs names both ends', () {
    expect(rangeReference(l, '87:1:1', '88:5:3'), "Al-A'la 1 – Al-Ghashiyah 5");
    expect(passageParts(l, '87:1:1', '88:5:3'), (
      "Al-A'la to Al-Ghashiyah",
      "Al-A'la 1 – Al-Ghashiyah 5",
    ));
  });

  test('malformed IDs never come back as text', () {
    expect(verseReference(l, 'page-3'), isEmpty);
    expect(rangeReference(l, 'x', '86:2:1'), 'At-Tariq, ayah 2');
  });
}
