import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/quran/quran_data.dart';

void main() {
  test('surah names display as plain Latin', () {
    expect(plainSurahName('Al-Fātiĥah'), 'Al-Fatihah');
    expect(plainSurahName("Al-'An`ām"), "Al-An'am");
    expect(plainSurahName('Āli `Imrān'), 'Ali Imran');
    expect(plainSurahName('`Abasa'), 'Abasa');
    expect(plainSurahName('Ađ-Đuĥaá'), 'Ad-Duha');
    expect(plainSurahName("Al-'A`lá"), "Al-A'la");
    expect(plainSurahName('Aş-Şāffāt'), 'As-Saffat');
    expect(plainSurahName('Ţāhā'), 'Taha');
  });

  test('every loaded surah name is plain ASCII', () async {
    WidgetsFlutterBinding.ensureInitialized();
    await QuranData.load();
    expect(QuranData.surahs, hasLength(114));
    for (final s in QuranData.surahs) {
      expect(
        RegExp(r"^[A-Za-z' -]+$").hasMatch(s.name),
        isTrue,
        reason: s.name,
      );
    }
  });
}
