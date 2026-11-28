import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/l10n/app_localizations.dart';
import 'package:madrasa_platform/lesson/homework_passage_picker.dart';
import 'package:madrasa_platform/lesson/pupil_lesson_homework.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/quran/quran_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(QuranData.load);
  test(
    'completed instructions stay in history without reviving superseded ones',
    () {
      LessonSession lesson(
        String date,
        String? instruction, {
        bool done = false,
      }) => LessonSession.fromJson({
        'id': date,
        'student_id': 'fixture',
        'teacher_id': 'teacher',
        'org_id': 'org',
        'mode': 'in_person',
        'track': 'reading',
        'started_at': date,
        'ended_at': date,
        'created_at': date,
        'current_page': 1,
        'text_hidden': false,
        'homework_instruction': instruction,
        'homework_completed_at': done ? date : null,
      });
      final old = lesson('2026-11-25', 'First'),
          newer = lesson('2026-11-26', 'Next'),
          empty = lesson('2026-11-27', null);
      expect(currentLessonHomework([old, empty]), same(old));
      expect(currentLessonHomework([old, newer, empty]), same(newer));
      expect(
        currentLessonHomework([old, lesson('2026-11-26', 'Next', done: true)]),
        isNull,
      );
    },
  );
  testWidgets('pupil homework spans printed pages using two real word hits', (
    t,
  ) async {
    (String, String)? result;
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              child: const Text('Open'),
              onPressed: () async {
                result = await showDialog<(String, String)>(
                  context: context,
                  builder: (_) => const HomeworkPassagePicker(
                    layout: MushafLayout.madani15,
                    page: 1,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    await t.runAsync(() => QuranData.page(1));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('quran-word-1:7:9')));
    await t.pump();
    await t.tap(find.byTooltip('Next page'));
    await t.runAsync(() => QuranData.page(2));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('quran-word-2:1:1')));
    await t.pump();
    await t.tap(find.text('Use this passage'));
    await t.pumpAndSettle();
    expect(result, ('1:7:9', '2:1:1'));
  });
}
