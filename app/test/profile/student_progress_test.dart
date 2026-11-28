import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/profile/student_progress.dart';

void main() {
  const stamp = '2026-11-27T15:00:00Z';
  const base = {'created_at': stamp, 'student_id': 'pupil'};
  LessonSession lesson(String id, {required bool ended}) =>
      LessonSession.fromJson({
        ...base,
        'id': id,
        'teacher_id': 'teacher',
        'org_id': 'school',
        'mode': 'online',
        'track': 'reading',
        'started_at': stamp,
        'ended_at': ended ? stamp : null,
        'current_page': 1,
        'text_hidden': false,
      });
  MistakeMark mark(String session, String word) => MistakeMark.fromJson({
    ...base,
    'id': 'mark',
    'session_id': session,
    'created_by': 'teacher',
    'type': 'tajweed',
    'word_id': word,
  });

  test(
    'last lesson practice uses the latest finished session and unique words in reading order',
    () {
      final progress = StudentProgress(
        [
          lesson('live', ended: false),
          lesson('recent', ended: true),
          lesson('old', ended: true),
        ],
        [
          mark('old', '1:1:1'),
          mark('live', '1:1:2'),
          mark('recent', '2:10:1'),
          mark('recent', '2:2:3'),
          mark('recent', '2:2:3'),
        ],
        [],
        [],
        [],
        {},
        [],
        [],
      );
      expect(progress.lastLessonWords, ['2:2:3', '2:10:1']);
    },
  );

  test('an unmarked last lesson clears the last lesson practice list', () {
    final progress = StudentProgress(
      [lesson('recent', ended: true), lesson('old', ended: true)],
      [mark('old', '1:4:2')],
      [],
      [],
      [],
      {'1:4:2': 3},
      [],
      [],
    );
    expect(progress.lastLessonWords, isEmpty);
    expect(progress.repeatedWords, {'1:4:2': 3});
  });
}
