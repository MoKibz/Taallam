import 'package:flutter/widgets.dart';
import '../lesson/call_issue.dart';

typedef CallIssueText = ({String title, String detail, String action});

CallIssueText callIssueText(BuildContext context, CallIssue issue) {
  final locale = Localizations.localeOf(context).languageCode;
  String text(String en, String ar, String ur) => switch (locale) {
    'ar' => ar,
    'ur' => ur,
    _ => en,
  };
  final reconnect = text('Reconnect', 'إعادة الاتصال', 'دوبارہ جڑیں');
  return switch (issue) {
    CallIssue.token => (
      title: text(
        'Couldn’t open the call',
        'تعذّر فتح المكالمة',
        'کال کھل نہیں سکی',
      ),
      detail: text(
        'Check your connection and try joining this lesson again.',
        'تحقق من اتصالك وحاول الانضمام إلى الدرس مجددًا.',
        'اپنا انٹرنیٹ چیک کریں اور سبق میں دوبارہ شامل ہوں۔',
      ),
      action: text(
        'Try joining again',
        'إعادة محاولة الانضمام',
        'دوبارہ شامل ہوں',
      ),
    ),
    CallIssue.network => (
      title: text(
        'Can’t reach the call',
        'تعذّر الاتصال بالمكالمة',
        'کال سے رابطہ نہیں ہو سکا',
      ),
      detail: text(
        'Check your internet connection. If you’re on public Wi-Fi, try another network.',
        'تحقق من اتصال الإنترنت. إذا كنت تستخدم شبكة عامة، فجرّب شبكة أخرى.',
        'اپنا انٹرنیٹ چیک کریں۔ عوامی وائی فائی پر ہیں تو دوسرا نیٹ ورک آزمائیں۔',
      ),
      action: reconnect,
    ),
    CallIssue.disconnected => (
      title: text('Call disconnected', 'انقطع الاتصال', 'کال منقطع ہو گئی'),
      detail: text(
        'Check your connection and rejoin the lesson audio.',
        'تحقق من اتصالك وأعد الانضمام إلى صوت الدرس.',
        'اپنا انٹرنیٹ چیک کریں اور سبق کی آواز سے دوبارہ جڑیں۔',
      ),
      action: reconnect,
    ),
    CallIssue.microphone => (
      title: text('Microphone is off', 'الميكروفون متوقف', 'مائیکروفون بند ہے'),
      detail: text(
        'Check your microphone and allow access in settings, then try again.',
        'تحقق من الميكروفون واسمح باستخدامه في الإعدادات ثم أعد المحاولة.',
        'مائیکروفون چیک کریں اور سیٹنگز میں اجازت دے کر دوبارہ کوشش کریں۔',
      ),
      action: text(
        'Retry microphone',
        'إعادة تشغيل الميكروفون',
        'مائیکروفون دوبارہ چلائیں',
      ),
    ),
    CallIssue.camera => (
      title: text('Camera is off', 'الكاميرا متوقفة', 'کیمرہ بند ہے'),
      detail: text(
        'Check your camera and allow access in settings, then try again.',
        'تحقق من الكاميرا واسمح باستخدامها في الإعدادات ثم أعد المحاولة.',
        'کیمرہ چیک کریں اور سیٹنگز میں اجازت دے کر دوبارہ کوشش کریں۔',
      ),
      action: text(
        'Retry camera',
        'إعادة تشغيل الكاميرا',
        'کیمرہ دوبارہ چلائیں',
      ),
    ),
    CallIssue.lessonJoin => (
      title: text(
        'Joining is incomplete',
        'لم يكتمل الانضمام',
        'شمولیت مکمل نہیں ہوئی',
      ),
      detail: text(
        'Your attendance hasn’t been confirmed. Try joining the lesson again.',
        'لم يتأكد حضورك بعد. حاول الانضمام إلى الدرس مجددًا.',
        'آپ کی حاضری کی تصدیق نہیں ہوئی۔ سبق میں دوبارہ شامل ہوں۔',
      ),
      action: text(
        'Try joining again',
        'إعادة محاولة الانضمام',
        'دوبارہ شامل ہوں',
      ),
    ),
  };
}
