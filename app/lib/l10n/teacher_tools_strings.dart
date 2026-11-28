import 'package:flutter/widgets.dart';

class TeacherToolsStrings {
  const TeacherToolsStrings(this.language);
  final String language;

  static TeacherToolsStrings of(BuildContext context) =>
      TeacherToolsStrings(Localizations.localeOf(context).languageCode);

  String _text(String en, String ar, String ur) => switch (language) {
    'ar' => ar,
    'ur' => ur,
    _ => en,
  };

  String get moreTools => _text('More tools', 'أدوات إضافية', 'مزید ٹولز');
  String get settings => _text('Settings', 'الإعدادات', 'ترتیبات');
  String get sort => _text('Sort pupils', 'ترتيب الطلاب', 'طلبہ کی ترتیب');
  String get byName => _text('Name', 'الاسم', 'نام');
  String get nextLesson => _text('Next lesson', 'الدرس القادم', 'اگلا سبق');
  String get recent => _text('Recent lesson', 'أحدث درس', 'حالیہ سبق');
  String get scheduled => _text('Scheduled', 'لديهم موعد', 'طے شدہ سبق');
}
