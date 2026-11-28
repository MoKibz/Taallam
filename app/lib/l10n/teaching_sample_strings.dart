import 'package:flutter/widgets.dart';

class TeachingSampleStrings {
  TeachingSampleStrings.of(BuildContext context)
    : _language = Localizations.localeOf(context).languageCode;
  final String _language;
  String _text(String en, String ar, String ur) => _language == 'ar'
      ? ar
      : _language == 'ur'
      ? ur
      : en;
  String get play => _text(
    'Watch teaching sample',
    'شاهد نموذج التدريس',
    'تدریس کا نمونہ دیکھیں',
  );
  String get pause =>
      _text('Pause video', 'إيقاف الفيديو مؤقتًا', 'ویڈیو روکیں');
  String get replay =>
      _text('Replay sample', 'إعادة تشغيل النموذج', 'نمونہ دوبارہ دیکھیں');
  String get retry => _text(
    'Video unavailable. Try again',
    'تعذّر تشغيل الفيديو. حاول مجددًا',
    'ویڈیو دستیاب نہیں۔ دوبارہ کوشش کریں',
  );
}
