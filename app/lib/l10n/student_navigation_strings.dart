import 'package:flutter/widgets.dart';

class StudentNavigationStrings {
  StudentNavigationStrings.of(BuildContext context)
    : language = Localizations.localeOf(context).languageCode;
  final String language;
  String get home => switch (language) {
    'ar' => 'الرئيسية',
    'ur' => 'ہوم',
    _ => 'Home',
  };
  String get backToHome => switch (language) {
    'ar' => 'العودة إلى الرئيسية',
    'ur' => 'ہوم پر واپس جائیں',
    _ => 'Back to home',
  };
  String get updates => switch (language) {
    'ar' => 'التحديثات',
    'ur' => 'تازہ معلومات',
    _ => 'Updates',
  };
  String get quran => switch (language) {
    'ar' => 'القرآن',
    'ur' => 'قرآن',
    _ => 'Quran',
  };
}
