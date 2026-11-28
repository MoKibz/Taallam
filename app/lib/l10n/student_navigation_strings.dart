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
  String get quran => switch (language) {
    'ar' => 'القرآن',
    'ur' => 'قرآن',
    _ => 'Quran',
  };
}
