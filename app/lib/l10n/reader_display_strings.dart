import 'package:flutter/widgets.dart';

class ReaderDisplayStrings {
  const ReaderDisplayStrings(this.language);
  final String language;
  static ReaderDisplayStrings of(BuildContext context) =>
      ReaderDisplayStrings(Localizations.localeOf(context).languageCode);
  String _text(String en, String ar, String ur) => switch (language) {
    'ar' => ar,
    'ur' => ur,
    _ => en,
  };
  String get searchSurah => _text(
    'Search by surah name or number',
    'ابحث باسم السورة أو رقمها',
    'سورت کے نام یا نمبر سے تلاش کریں',
  );
  String get readingRecord => _text(
    'Quran reading record',
    'سجل قراءة القرآن',
    'قرآن کی تلاوت کا ریکارڈ',
  );
  String get recordUnavailable => _text(
    'Could not save the Quran reading record.',
    'تعذّر حفظ سجل قراءة القرآن.',
    'قرآن کی تلاوت کا ریکارڈ محفوظ نہیں ہو سکا۔',
  );
  String get saveRecord => _text(
    'Save Quran reading record',
    'حفظ سجل قراءة القرآن',
    'قرآن کی تلاوت کا ریکارڈ محفوظ کریں',
  );
  String get recordSaved => _text(
    'Quran reading record saved',
    'تم حفظ سجل قراءة القرآن',
    'قرآن کی تلاوت کا ریکارڈ محفوظ ہو گیا',
  );
  String get printed => _text('Printed page', 'الصفحة المطبوعة', 'مطبوعہ صفحہ');
  String get flowing => _text('Flowing text', 'نص مرن', 'رواں متن');
  String get smaller => _text('Make smaller', 'تصغير', 'چھوٹا کریں');
  String get larger => _text('Make larger', 'تكبير', 'بڑا کریں');
  String get size => _text('Reading size', 'حجم القراءة', 'پڑھنے کا سائز');
  String get markers =>
      _text('Reading markers', 'ألوان علامات القراءة', 'پڑھنے کے نشان');
  String get yellowRed => _text(
    'Yellow start · Red end',
    'بداية صفراء · نهاية حمراء',
    'پیلا آغاز · سرخ اختتام',
  );
  String get greenRed => _text(
    'Green start · Red end',
    'بداية خضراء · نهاية حمراء',
    'سبز آغاز · سرخ اختتام',
  );
  String get redYellow => _text(
    'Red start · Yellow end',
    'بداية حمراء · نهاية صفراء',
    'سرخ آغاز · پیلا اختتام',
  );
}
