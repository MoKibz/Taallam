import 'teacher_action_strings.dart';

class WrapStrings extends TeacherActionStrings {
  WrapStrings.of(super.context) : super.of();
  String get instruction => label(
    'Homework for the pupil',
    'واجب للطالب',
    'طالب علم کے لیے گھر کا کام',
  );
  String get privateNote =>
      label('Private teaching note', 'ملاحظة خاصة للمعلم', 'استاد کا نجی نوٹ');
  String get choose =>
      label('Choose a passage', 'اختر المقطع', 'سبق کا حصہ منتخب کریں');
  String get first => label(
    'Tap the first word, or drag across a passage.',
    'اضغط الكلمة الأولى أو اسحب عبر المقطع.',
    'پہلا لفظ دبائیں یا عبارت پر گھسیٹیں۔',
  );
  String get last => label(
    'Tap the last word. You can turn the page.',
    'اضغط الكلمة الأخيرة. يمكنك الانتقال إلى صفحة أخرى.',
    'آخری لفظ دبائیں۔ آپ صفحہ بدل سکتے ہیں۔',
  );
  String get use =>
      label('Use this passage', 'استخدم هذا المقطع', 'یہ حصہ منتخب کریں');
}
