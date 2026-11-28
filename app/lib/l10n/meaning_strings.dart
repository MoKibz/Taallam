import 'package:flutter/widgets.dart';

({String verses, String words}) meaningLabels(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'ar' => (verses: 'الآيات كاملة', words: 'كلمة بكلمة'),
      'ur' => (verses: 'مکمل آیات', words: 'لفظ بہ لفظ'),
      _ => (verses: 'Full verses', words: 'Word by word'),
    };
