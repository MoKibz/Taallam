import 'package:flutter/widgets.dart';

class RecapStrings {
  RecapStrings.of(BuildContext context)
    : language = Localizations.localeOf(context).languageCode;
  final String language;
  String text(String en, String ar, String ur) => switch (language) {
    'ar' => ar,
    'ur' => ur,
    _ => en,
  };
  String get title => text('Recap', 'مراجعة', 'دہرائی');
  String get homeHint => text(
    'Practise the lines your teacher marked.',
    'تدرّب على الأسطر التي علّمها معلّمك.',
    'استاد کی نشان زدہ سطروں کی مشق کریں۔',
  );
  String get empty => text(
    'No marked lines yet',
    'لا توجد أسطر معلّمة بعد',
    'ابھی کوئی نشان زدہ سطر نہیں',
  );
  String get emptyHint => text(
    'Lines will appear here after a lesson with a teacher correction.',
    'ستظهر الأسطر هنا بعد درس سجّل فيه المعلّم تصحيحًا.',
    'جب کسی مکمل سبق میں استاد نشان لگائیں گے تو سطر یہاں آئے گی۔',
  );
  String progress(int n, int total) =>
      text('Line $n of $total', 'السطر $n من $total', 'سطر $n از $total');
  String line(int n) => text('Line $n', 'السطر $n', 'سطر $n');
  String get instruction => text(
    'Listen to the ayah, then read the highlighted line aloud. Repeat the marked words at your own pace.',
    'استمع إلى الآية، ثم اقرأ السطر المظلّل بصوت مسموع. كرّر الكلمات المعلّمة على مهل.',
    'آیت سنیں، پھر نمایاں سطر بلند آواز سے پڑھیں۔ نشان زدہ الفاظ اپنی رفتار سے دہرائیں۔',
  );
  String get previous => text('Previous line', 'السطر السابق', 'پچھلی سطر');
  String get next => text('Next line', 'السطر التالي', 'اگلی سطر');
  String get finish =>
      text('Finish recap', 'إنهاء المراجعة', 'دہرائی مکمل کریں');
  String listen(String verse) => text(
    'Listen to $verse on Quran.com',
    'استمع إلى $verse على Quran.com',
    'Quran.com پر $verse سنیں',
  );
}
