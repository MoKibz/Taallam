import 'package:flutter/widgets.dart';

class ProviderProfileStrings {
  ProviderProfileStrings.of(BuildContext context)
    : language = Localizations.localeOf(context).languageCode;

  final String language;

  String get edit => switch (language) {
    'ar' => 'ملف سوق التعليم',
    'ur' => 'مارکیٹ پلیس پروفائل',
    _ => 'Marketplace profile',
  };

  String get preview => switch (language) {
    'ar' => 'معاينة الملف',
    'ur' => 'پروفائل کا پیش منظر',
    _ => 'Preview profile',
  };

  String get individual => switch (language) {
    'ar' => 'معلّم مستقل',
    'ur' => 'انفرادی استاد',
    _ => 'Independent teacher',
  };

  String get madrasa => switch (language) {
    'ar' => 'مدرسة',
    'ur' => 'مدرسہ',
    _ => 'Madrasa',
  };

  String get teaching => switch (language) {
    'ar' => 'طريقة التدريس',
    'ur' => 'طریقۂ تدریس',
    _ => 'Teaching approach',
  };

  String get lessonDetails => switch (language) {
    'ar' => 'الدروس المشمولة',
    'ur' => 'شامل اسباق',
    _ => 'Lessons included',
  };

  String get teacherQualifications => switch (language) {
    'ar' => 'المؤهلات التعليمية',
    'ur' => 'تدریسی اسناد',
    _ => 'Teaching qualifications',
  };

  String get schoolQualifications => switch (language) {
    'ar' => 'عن فريق التدريس',
    'ur' => 'اساتذہ کا تعارف',
    _ => 'About the teaching team',
  };

  String get teachingSample => switch (language) {
    'ar' => 'نموذج من الدرس',
    'ur' => 'تدریس کا نمونہ',
    _ => 'Teaching sample',
  };

  String get videoLink => switch (language) {
    'ar' => 'رابط الفيديو التعليمي',
    'ur' => 'تدریسی ویڈیو کا لنک',
    _ => 'Teaching video link',
  };

  String get videoHelp => switch (language) {
    'ar' => 'استخدم رابط HTTPS لملف MP4 يظهر فيه شخص بالغ يقدّم درسًا.',
    'ur' => 'کسی بالغ استاد کی تدریسی MP4 ویڈیو کا HTTPS لنک دیں۔',
    _ => 'Use an HTTPS link to an MP4 of an adult teaching.',
  };

  String get useLink => switch (language) {
    'ar' => 'رابط فيديو',
    'ur' => 'ویڈیو لنک',
    _ => 'Video link',
  };

  String get noVideo => switch (language) {
    'ar' => 'بلا نموذج',
    'ur' => 'کوئی نمونہ نہیں',
    _ => 'No sample',
  };

  String get readingSample => switch (language) {
    'ar' => 'نموذج القراءة',
    'ur' => 'پڑھنے کا نمونہ',
    _ => 'Reading demo',
  };

  String get revisionSample => switch (language) {
    'ar' => 'نموذج المراجعة',
    'ur' => 'دہرائی کا نمونہ',
    _ => 'Revision demo',
  };

  String get price => switch (language) {
    'ar' => 'السعر الشهري',
    'ur' => 'ماہانہ فیس',
    _ => 'Monthly price',
  };

  String get currency => switch (language) {
    'ar' => 'العملة',
    'ur' => 'کرنسی',
    _ => 'Currency',
  };

  String get everyMonth => switch (language) {
    'ar' => 'شهريًا',
    'ur' => 'فی ماہ',
    _ => 'per month',
  };

  String get priceInvalid => switch (language) {
    'ar' => 'أدخل السعر الشهري بالعملة المختارة.',
    'ur' => 'منتخب کرنسی میں ماہانہ فیس درج کریں۔',
    _ => 'Enter a monthly price in the selected currency.',
  };

  String get codeInvalid => switch (language) {
    'ar' => 'أدخل رمز العملة المكوّن من ثلاثة أحرف.',
    'ur' => 'کرنسی کا تین حروف والا کوڈ درج کریں۔',
    _ => 'Enter a three-letter currency code.',
  };

  String get linkInvalid => switch (language) {
    'ar' => 'أدخل رابط HTTPS مباشرًا ينتهي بـ ‎.mp4.',
    'ur' => 'براہِ راست HTTPS لنک دیں جس کے آخر میں ‎.mp4 ہو۔',
    _ => 'Enter a direct HTTPS link ending in .mp4.',
  };

  String get needsDescription => switch (language) {
    'ar' => 'أضف وصفًا لطريقة التدريس قبل النشر.',
    'ur' => 'شائع کرنے سے پہلے اپنا طریقۂ تدریس بیان کریں۔',
    _ => 'Add a teaching approach before publishing.',
  };

  String get draft => switch (language) {
    'ar' => 'مسودة',
    'ur' => 'مسودہ',
    _ => 'Draft',
  };

  String get live => switch (language) {
    'ar' => 'منشور',
    'ur' => 'شائع شدہ',
    _ => 'Published',
  };

  String get saveDraft => switch (language) {
    'ar' => 'حفظ المسودة',
    'ur' => 'مسودہ محفوظ کریں',
    _ => 'Save draft',
  };

  String get saveChanges => switch (language) {
    'ar' => 'حفظ التغييرات',
    'ur' => 'تبدیلیاں محفوظ کریں',
    _ => 'Save changes',
  };

  String get publish => switch (language) {
    'ar' => 'نشر الملف',
    'ur' => 'پروفائل شائع کریں',
    _ => 'Publish profile',
  };

  String get unpublish => switch (language) {
    'ar' => 'إلغاء النشر',
    'ur' => 'اشاعت واپس لیں',
    _ => 'Unpublish',
  };

  String get savedDraft => switch (language) {
    'ar' => 'حُفظت مسودة الملف',
    'ur' => 'پروفائل کا مسودہ محفوظ ہو گیا',
    _ => 'Profile draft saved',
  };

  String get savedLive => switch (language) {
    'ar' => 'حُفظ ملف سوق التعليم',
    'ur' => 'مارکیٹ پلیس پروفائل محفوظ ہو گیا',
    _ => 'Marketplace profile saved',
  };

  String get unpublished => switch (language) {
    'ar' => 'أُزيل الملف من سوق التعليم',
    'ur' => 'پروفائل مارکیٹ پلیس سے ہٹا دیا گیا',
    _ => 'Profile removed from the marketplace',
  };

  String get pendingCheck => switch (language) {
    'ar' => 'يمكنك النشر بعد التحقق من مؤهلاتك.',
    'ur' => 'اسناد کی تصدیق کے بعد آپ پروفائل شائع کر سکیں گے۔',
    _ => 'You can publish after your qualifications have been checked.',
  };

  String get publishQuestion => switch (language) {
    'ar' => 'هل تريد نشر هذا الملف؟',
    'ur' => 'یہ پروفائل شائع کریں؟',
    _ => 'Publish this profile?',
  };

  String get publishDetails => switch (language) {
    'ar' => 'سيتمكن أولياء الأمور والطلاب من فتح هذا الملف.',
    'ur' => 'والدین اور طلبہ یہ پروفائل دیکھ سکیں گے۔',
    _ => 'Parents and pupils will be able to open this profile.',
  };

  String get unpublishQuestion => switch (language) {
    'ar' => 'هل تريد إزالة هذا الملف من سوق التعليم؟',
    'ur' => 'یہ پروفائل مارکیٹ پلیس سے ہٹا دیں؟',
    _ => 'Remove this profile from the marketplace?',
  };

  String get unpublishDetails => switch (language) {
    'ar' => 'ستُحفظ بياناتك كمسودة.',
    'ur' => 'آپ کی تفصیلات مسودے کے طور پر محفوظ ہوں گی۔',
    _ => 'Your details will be saved as a draft.',
  };

  String get views => switch (language) {
    'ar' => 'مشاهدات الملف',
    'ur' => 'پروفائل کے مشاہدات',
    _ => 'Profile views',
  };

  String get changeVideo => switch (language) {
    'ar' => 'الفيديو التعليمي',
    'ur' => 'تدریسی ویڈیو',
    _ => 'Teaching video',
  };

  String get reading => switch (language) {
    'ar' => 'القراءة',
    'ur' => 'ناظرہ',
    _ => 'Reading',
  };

  String get hifz => switch (language) {
    'ar' => 'الحفظ',
    'ur' => 'حفظ',
    _ => 'Hifz',
  };

  String get both => switch (language) {
    'ar' => 'القراءة والحفظ',
    'ur' => 'ناظرہ اور حفظ',
    _ => 'Reading and hifz',
  };

  String get programmes => switch (language) {
    'ar' => 'البرامج',
    'ur' => 'کورسز',
    _ => 'Programmes',
  };

  String get addProgramme => switch (language) {
    'ar' => 'إضافة برنامج',
    'ur' => 'کورس شامل کریں',
    _ => 'Add programme',
  };

  String get editProgramme => switch (language) {
    'ar' => 'تعديل البرنامج',
    'ur' => 'کورس میں ترمیم کریں',
    _ => 'Edit programme',
  };

  String get programmeName => switch (language) {
    'ar' => 'اسم البرنامج',
    'ur' => 'کورس کا نام',
    _ => 'Programme name',
  };

  String get applyProgramme => switch (language) {
    'ar' => 'تطبيق',
    'ur' => 'لاگو کریں',
    _ => 'Apply',
  };

  String get photoUrl => switch (language) {
    'ar' => 'رابط صورة المعلّم',
    'ur' => 'استاد کی تصویر کا لنک',
    _ => 'Teacher photo link',
  };

  String get logoUrl => switch (language) {
    'ar' => 'رابط شعار المدرسة',
    'ur' => 'مدرسے کے لوگو کا لنک',
    _ => 'Madrasa logo link',
  };

  String get photoInvalid => switch (language) {
    'ar' => 'أدخل رابط صورة يستخدم HTTPS.',
    'ur' => 'تصویر کا HTTPS لنک درج کریں۔',
    _ => 'Enter an HTTPS image link.',
  };

  String get removeProgramme => switch (language) {
    'ar' => 'إزالة البرنامج',
    'ur' => 'کورس ہٹائیں',
    _ => 'Remove programme',
  };

  String get optional => switch (language) {
    'ar' => 'اختياري',
    'ur' => 'اختیاری',
    _ => 'Optional',
  };
}
