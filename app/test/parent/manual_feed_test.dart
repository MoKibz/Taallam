import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/parent/update_store.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> row(String id, String date, {bool manual = false}) => {
  'id': id,
  'created_at': date,
  'session_id': manual ? null : 'lesson',
  'student_id': 'fictional',
  'language': 'en',
  'body': 'Fictional draft',
  'status': 'draft',
};
void main() {
  test('both feeds stay in order as manual and lesson drafts change', () async {
    final lessons = StreamController<List<Map<String, dynamic>>>(),
        manual = StreamController<List<Map<String, dynamic>>>();
    final events = <List<String>>[];
    final sub = mergeMessageStreams([
      lessons.stream,
      manual.stream,
    ]).listen((items) => events.add(items.map((m) => m.message.id).toList()));
    lessons.add([row('lesson', '2026-11-27')]);
    manual.add([row('manual', '2026-11-28', manual: true)]);
    await Future<void>.delayed(Duration.zero);
    manual.add([]);
    await Future<void>.delayed(Duration.zero);
    expect(events, [
      ['manual', 'lesson'],
      ['lesson'],
    ]);
    await sub.cancel();
    expect(lessons.hasListener, isFalse);
    expect(manual.hasListener, isFalse);
    await lessons.close();
    await manual.close();
  });
  test(
    'legacy server without manual table still exposes the original lesson drafts',
    () async {
      final missing = Stream<List<Map<String, dynamic>>>.error(
        const PostgrestException(message: 'Missing table', code: 'PGRST205'),
      );
      final items = await mergeMessageStreams([
        Stream.value([row('lesson', '2026-11-27')]),
        missing,
      ]).first;
      expect(items.single.message.id, 'lesson');
    },
  );
}
