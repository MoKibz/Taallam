import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/lesson/lesson_channel.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

// Opt-in: uses the local seeded stack and leaves a completed fictional lesson.
// flutter test test/lesson/lesson_local_test.dart --dart-define-from-file=.env
void main() {
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_ANON_KEY');
  final local = {
    'localhost',
    '127.0.0.1',
    '::1',
  }.contains(Uri.tryParse(url)?.host);
  test(
    'online marks reach a second signed-in client in under a second and survive reconnect',
    () async {
      final teacher = SupabaseClient(url, key),
          student = SupabaseClient(url, key);
      addTearDown(() async {
        await teacher.dispose();
        await student.dispose();
      });
      const password = 'Madrasa-Demo-2026!';
      await teacher.auth.signInWithPassword(
        email: 'amina@madrasa.test',
        password: password,
      );
      await student.auth.signInWithPassword(
        email: 'zayd@madrasa.test',
        password: password,
      );
      final pupil =
          (await student.from('students').select('id').single())['id']
              as String;
      final assignment = await teacher
          .from('assignments')
          .select('org_id')
          .eq('student_id', pupil)
          .eq('teacher_id', teacher.auth.currentUser!.id)
          .isFilter('ended_at', null)
          .single();
      final id = const Uuid().v4();
      await teacher.from('sessions').insert({
        'id': id,
        'student_id': pupil,
        'teacher_id': teacher.auth.currentUser!.id,
        'org_id': assignment['org_id'],
        'mode': 'online',
        'track': 'reading',
        'attendance': null,
      });
      final teaching = LessonChannel(teacher, id);
      var listening = LessonChannel(student, id);
      addTearDown(() {
        teaching.dispose();
        listening.dispose();
      });
      await teaching.open();
      await listening.open();
      await waitFor(() => teaching.subscribed && listening.subscribed);
      await student.rpc('join_lesson', params: {'p_session': id});
      final mark = {
        'id': const Uuid().v4(),
        'word_id': '1:4:2',
        'type': 'tajweed',
        'note': null,
      };
      await teaching.setPage(604);
      await teaching.setRange('112:1:1', '112:4:5');
      await teaching.setHidden(true);
      final timer = Stopwatch()..start();
      final arrived = Completer<void>();
      void onMark() {
        if (listening.page.marks.containsKey(mark['id']) &&
            !arrived.isCompleted) {
          arrived.complete();
        }
      }

      listening.addListener(onMark);
      final saved = teaching.addMark(mark);
      await arrived.future.timeout(const Duration(seconds: 1));
      timer.stop();
      // Printed evidence distinguishes timing this client's state update from a device paint.
      debugPrint(
        'Realtime mark reached the second client in ${timer.elapsedMilliseconds} ms.',
      );
      await saved;
      listening.removeListener(onMark);
      expect(listening.page.marks[mark['id']]!['type'], 'tajweed');
      listening.dispose();
      listening = LessonChannel(student, id);
      await listening.open();
      expect(listening.page.marks[mark['id']]!['word_id'], '1:4:2');
      expect(
        (
          listening.page.page,
          listening.page.hidden,
          listening.page.from,
          listening.page.to,
        ),
        (604, true, '112:1:1', '112:4:5'),
      );
      await waitFor(() => listening.subscribed);
      await teaching.removeMark(mark['id']!);
      await waitFor(() => listening.page.marks.isEmpty);
      final group = const Uuid().v4();
      final phrase = [
        for (var i = 0; i < 2; i++)
          {
            ...mark,
            'id': const Uuid().v4(),
            'word_id': '1:4:${i + 1}',
            'annotation_id': group,
            'annotation_word_index': i,
          },
      ];
      await expectLater(
        teaching.addMarks([
          phrase.first,
          {...phrase.last, 'type': 'invalid'},
        ]),
        throwsA(isA<PostgrestException>()),
      );
      await listening.refresh();
      expect(listening.page.marks, isEmpty);
      await teaching.addMarks(phrase);
      await waitFor(() => listening.page.marks.length == 2);
      await listening.refresh();
      expect(
        listening.page.marks.keys,
        containsAll(phrase.map((mark) => mark['id'])),
      );
      final extra = {...mark, 'id': const Uuid().v4(), 'word_id': '1:4:1'};
      await teaching.addMark(extra);
      await waitFor(() => listening.page.marks.length == 3);
      await listening.refresh();
      expect(listening.page.annotations.length, 2);
      final savedPhrase = listening.page.annotations.singleWhere(
        (a) => a.length == 2,
      );
      expect(savedPhrase.map((m) => m['word_id']), ['1:4:1', '1:4:2']);
      await teaching.removeAnnotation(savedPhrase);
      await waitFor(() => listening.page.marks.length == 1);
      await listening.refresh();
      expect(listening.page.marks.keys.single, extra['id']);
      // A failed wrap-up may already have broadcast session.end. Both screens
      // must retain their call until the persisted lesson has ended.
      await expectLater(
        teaching.end({
          'grades': [
            {'task_id': const Uuid().v4(), 'status': 'done'},
          ],
          'next_tasks': [],
          'note': null,
        }),
        throwsA(isA<FunctionException>()),
      );
      await listening.refresh();
      expect(listening.session?.endedAt, isNull);
      await teaching.end({'grades': [], 'next_tasks': [], 'note': null});
      await waitFor(() => listening.session?.endedAt != null);
      expect(listening.session?.attendance?.name, 'present');
      debugPrint('Completed test session $id.');
    },
    skip: !local || key.isEmpty,
    timeout: const Timeout(Duration(seconds: 60)),
  );
}

Future<void> waitFor(bool Function() predicate) async {
  final clock = Stopwatch()..start();
  while (!predicate()) {
    if (clock.elapsed > const Duration(seconds: 10)) {
      fail('Timed out waiting for lesson state');
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
