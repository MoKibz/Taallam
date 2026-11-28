import 'dart:ui';

class FamilySignupStrings {
  const FamilySignupStrings(this.locale);
  final Locale locale;

  String _text(String en, String ur, String ar) =>
      switch (locale.languageCode) {
        'ur' => ur,
        'ar' => ar,
        _ => en,
      };

  String get guardianName =>
      _text('Guardian’s name', 'سرپرست کا نام', 'اسم ولي الأمر');
  String get phone => _text(
    'Phone number (optional)',
    'فون نمبر (اختیاری)',
    'رقم الهاتف (اختياري)',
  );
  String get saveProgress =>
      _text('Save progress', 'پیش رفت محفوظ کریں', 'حفظ التقدم');
  String get saved => _text(
    'Progress saved. You can return later.',
    'پیش رفت محفوظ ہو گئی۔ آپ بعد میں واپس آ سکتے ہیں۔',
    'حُفظ التقدم. يمكنك العودة لاحقًا.',
  );
  String get finish =>
      _text('Complete signup', 'اندراج مکمل کریں', 'إكمال التسجيل');
  String get done =>
      _text('Signup complete', 'اندراج مکمل ہو گیا', 'اكتمل التسجيل');
  String get unavailable => _text(
    'Check that your invitation is current and you signed in with the email address your teacher invited.',
    'یقینی بنائیں کہ دعوت ابھی کارآمد ہے اور آپ نے استاد کی دعوت والے ای میل پتے سے سائن ان کیا ہے۔',
    'تحقق من صلاحية الدعوة ومن تسجيل الدخول بالبريد الإلكتروني الذي دعاه المعلم.',
  );
  String get conflict => _text(
    'Your saved details have changed. Reopen the form to see the latest version.',
    'محفوظ تفصیلات بدل گئی ہیں۔ تازہ تفصیلات دیکھنے کے لیے فارم دوبارہ کھولیں۔',
    'تغيّرت البيانات المحفوظة. افتح النموذج مجددًا للاطلاع على أحدث نسخة.',
  );
  String get reopen => _text(
    'Reopen saved form',
    'محفوظ فارم دوبارہ کھولیں',
    'إعادة فتح النموذج المحفوظ',
  );
}
