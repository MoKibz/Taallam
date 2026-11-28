import '../l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

typedef UpdateText = ({String body, String simple});

String languageName(AppLocalizations l, String code) => switch (code) {
  'ur' => l.familyUrdu,
  'ar' => l.familyArabic,
  'en' => l.familyEnglish,
  _ => code,
};

TextDirection messageDirection(String language) =>
    {'ur', 'ar'}.contains(language) ? TextDirection.rtl : TextDirection.ltr;
