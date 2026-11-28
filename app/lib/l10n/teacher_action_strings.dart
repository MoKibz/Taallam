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
  String audience(String pupil, List<String> guardians) => guardians.isEmpty
      ? label(
          'No linked parent or guardian can receive updates for $pupil.',
          'لا يوجد ولي أمر مرتبط يمكنه استلام تحديثات $pupil.',
          '$pupil کے لیے کوئی منسلک والد یا سرپرست اپ ڈیٹ نہیں لے سکتا۔',
        )
      : label(
          'To $pupil’s linked parent/guardian${guardians.length == 1 ? '' : 's'}: ${guardians.join(', ')}',
          'إلى ولي أمر $pupil المرتبط: ${guardians.join('، ')}',
          '$pupil کے منسلک والد/سرپرست کو: ${guardians.join('، ')}',
        );
  String get blankFeedback => label(
    'Write your own feedback below. Nothing is filled in for you.',
    'اكتب ملاحظتك بنفسك أدناه. لن يُملأ النص تلقائيًا.',
    'اپنی رائے نیچے خود لکھیں۔ کوئی متن خودکار طور پر شامل نہیں ہوگا۔',
  );
  String get noRecipient => label(
    'No linked parent or guardian can receive this update yet.',
    'لا يوجد ولي أمر مرتبط يمكنه استلام هذا التحديث الآن.',
    'ابھی کوئی منسلک والد یا سرپرست یہ اپ ڈیٹ نہیں لے سکتا۔',
  );
  String get noTranslation => label(
    'No text is translated for you. Write and check the message yourself.',
    'لن تتم ترجمة النص لك. اكتب الرسالة بنفسك وراجعها.',
    'متن کا ترجمہ نہیں کیا جائے گا۔ پیغام خود لکھیں اور جانچیں۔',
  );
  String get confirmLanguage => label(
    'I wrote and checked this message in this language.',
    'كتبت هذه الرسالة بهذه اللغة وراجعتها.',
    'میں نے یہ پیغام اسی زبان میں لکھا اور جانچا ہے۔',
  );
}
