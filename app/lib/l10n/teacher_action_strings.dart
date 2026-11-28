import 'package:flutter/widgets.dart';

class TeacherActionStrings {
  TeacherActionStrings.of(BuildContext c)
    : language = Localizations.localeOf(c).languageCode;
  final String language;
  String label(String en, String ar, String ur) => switch (language) {
    'ar' => ar,
    'ur' => ur,
    _ => en,
  };
  String get endLesson => label(
    'End lesson for everyone',
    'إنهاء الدرس للجميع',
    'سب کے لیے سبق ختم کریں',
  );
  String get endingLesson =>
      label('Ending lesson…', 'جارٍ إنهاء الدرس…', 'سبق ختم کیا جا رہا ہے…');
  String get endFailed => label(
    'Couldn’t end the lesson. Your entries are still here. Try again.',
    'تعذّر إنهاء الدرس. ما زالت إدخالاتك محفوظة هنا. حاول مجددًا.',
    'سبق ختم نہیں ہو سکا۔ آپ کی درج کردہ معلومات یہاں موجود ہیں۔ دوبارہ کوشش کریں۔',
  );
  String get write => label('Write an update', 'كتابة تحديث', 'اپ ڈیٹ لکھیں');
  String get draft => label('Save draft', 'حفظ المسودة', 'مسودہ محفوظ کریں');
  String get privateDraft => label(
    'Draft for teacher review. The family receives this update when you approve and send it.',
    'المسودات مرئية للمعلمين فقط. تظهر للأسرة بعد الموافقة والإرسال.',
    'مسودے صرف اساتذہ دیکھ سکتے ہیں۔ منظوری اور ارسال کے بعد گھر والے اپ ڈیٹ دیکھ سکیں گے۔',
  );
  String get manual =>
      label('Teacher update', 'تحديث من المعلم', 'استاد کی اپ ڈیٹ');
  String get summary => label('Lesson summary', 'ملخص الدرس', 'سبق کا خلاصہ');
  String get discard => label('Discard draft', 'حذف المسودة', 'مسودہ حذف کریں');
  String get discardQuestion => label(
    'Discard this unsent draft?',
    'هل تريد حذف هذه المسودة غير المرسلة؟',
    'یہ غیر ارسال شدہ مسودہ حذف کریں؟',
  );
  String get send =>
      label('Approve and send', 'موافقة وإرسال', 'منظور کریں اور بھیجیں');
  String get preview =>
      label('Review and send', 'مراجعة وإرسال', 'جائزہ لیں اور بھیجیں');
  String get saved =>
      label('Draft saved', 'تم حفظ المسودة', 'مسودہ محفوظ ہو گیا');
  String get pupil =>
      label('Choose a pupil', 'اختر طالبًا', 'طالب علم منتخب کریں');
}
