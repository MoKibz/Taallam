import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/lesson/lesson_channel.dart';

void main() {
  test(
    'overlapping annotations stay separate and group undo preserves older marks',
    () {
      final page = LessonPageState();
      final rows = [
        {'id': 'old', 'word_id': '1:4:1'},
        {
          'id': 'b',
          'word_id': '1:4:2',
          'annotation_id': 'phrase',
          'annotation_word_index': 1,
        },
        {
          'id': 'a',
          'word_id': '1:4:1',
          'annotation_id': 'phrase',
          'annotation_word_index': 0,
        },
      ];
      for (final row in rows) {
        page.apply('mark.add', row);
      }
      final phrase = page.annotations.first;
      expect(phrase.map((row) => row['id']), ['a', 'b']);
      for (final row in phrase) {
        page.apply('mark.remove', {'id': row['id']});
      }
      expect(page.annotations.single.single['id'], 'old');
    },
  );
  test(
    'duplicated broadcasts preserve a single mark and removal is idempotent',
    () {
      final page = LessonPageState();
      final mark = {
        'id': 'm1',
        'word_id': '1:4:2',
        'type': 'tajweed',
        'note': null,
      };
      page.apply('mark.add', mark);
      page.apply('mark.add', mark);
      expect(page.marks.length, 1);
      expect(page.marks['m1']!['type'], 'tajweed');
      page.apply('mark.remove', {'id': 'm1'});
      page.apply('mark.remove', {'id': 'm1'});
      expect(page.marks, isEmpty);
    },
  );

  test(
    'shared page, inclusive range and hifz visibility use the event payload',
    () {
      final page = LessonPageState();
      page.apply('page.goto', {'page': 604});
      page.apply('range.set', {'from_word': '112:1:1', 'to_word': '112:4:5'});
      page.apply('text.hidden', {'hidden': true});
      expect(
        (page.page, page.from, page.to, page.hidden),
        (604, '112:1:1', '112:4:5', true),
      );
    },
  );
}
