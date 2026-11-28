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
