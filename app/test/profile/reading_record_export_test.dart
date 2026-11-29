import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations_en.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/profile/reading_record_export.dart';
import 'package:madrasa_platform/profile/student_progress.dart';
import 'package:madrasa_platform/quran/quran_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('exports the licensed passage and escapes correction notes', () async {
    const start = '2026-11-29T10:00:00Z';
    final child = Student.fromJson({
      'id': 'pupil',
      'full_name': 'Ahmed',
      'track': 'reading',
      'mushaf_layout': 'madani15',
      'created_at': start,
    });
    final lesson = LessonSession.fromJson({
      'id': 'lesson',
      'student_id': child.id,
      'teacher_id': 'teacher',
      'org_id': 'school',
      'mode': 'in_person',
      'track': 'reading',
      'started_at': start,
      'ended_at': '2026-11-29T10:15:00Z',
      'created_at': start,
      'current_page': 1,
      'text_hidden': false,
      'from_word': '1:1:1',
      'to_word': '1:1:4',
      'attendance': 'present',
    });
    final mark = MistakeMark.fromJson({
      'id': 'correction',
      'student_id': child.id,
      'session_id': lesson.id,
      'word_id': '1:1:2',
      'type': 'tajweed',
      'note': 'Repeat <slowly> & pause.',
      'created_by': 'teacher',
      'created_at': start,
    });
    final record = StudentProgress([lesson], [mark], [], [], [], {}, [], []);
    final html = utf8.decode(
      await readingRecordHtml(AppLocalizationsEn(), child, record),
    );
    final words = await QuranData.indopakTextOnPage(1);
    expect(html, contains('<mark>${words['1:1:2']}</mark>'));
    expect(html, contains(words['1:1:4']));
    expect(html, contains('Repeat &lt;slowly&gt; &amp; pause.'));
    expect(html, contains('DigitalKhatt contributors'));
  });
}
