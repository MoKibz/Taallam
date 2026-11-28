import 'package:flutter/widgets.dart';

class FamilyMarketplaceStrings {
  FamilyMarketplaceStrings.of(BuildContext context)
    : language = Localizations.localeOf(context).languageCode;
  final String language;

  String get title => switch (language) {
    'ar' => 'سوق التعليم',
    'ur' => 'مارکیٹ پلیس',
    _ => 'Marketplace',
  };
  String get teacher => switch (language) {
    'ar' => 'معلّم مستقل',
    'ur' => 'انفرادی استاد',
    _ => 'Independent teacher',
  };
  String get madrasa => switch (language) {
    'ar' => 'مدرسة',
    'ur' => 'مدرسہ',
    _ => 'Madrasa',
  };
  String get empty => switch (language) {
    'ar' => 'لا توجد ملفات منشورة بعد.',
    'ur' => 'ابھی کوئی پروفائل شائع نہیں ہوا۔',
    _ => 'No teaching profiles have been published yet.',
  };
  String get enrolled => switch (language) {
    'ar' => 'يمكنك الاطّلاع على الملفات. أكمل المغادرة قبل طلب مكان جديد.',
    'ur' =>
      'آپ پروفائل دیکھ سکتے ہیں۔ نئی جگہ کی درخواست کے لیے پہلے موجودہ داخلہ ختم کریں۔',
    _ =>
      'You can explore profiles. Complete the current enrolment before requesting another place.',
  };
  String get needsPupil => switch (language) {
    'ar' => 'أضف طالبًا لطلب مكان.',
    'ur' => 'داخلے کی درخواست کے لیے طالب علم شامل کریں۔',
    _ => 'Add a pupil to request a place.',
  };
  String requestFor(String name) => switch (language) {
    'ar' => 'طلب مكان للطالب $name',
    'ur' => '$name کے لیے جگہ کی درخواست',
    _ => 'Request a place for $name',
  };
}
