import 'package:flutter/widgets.dart';

String readerSelectLetters(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'ar' => 'اختيار الحروف والحركات',
      'ur' => 'حروف اور اعراب منتخب کریں',
      _ => 'Select letters and marks',
    };
