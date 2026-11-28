import 'package:flutter_test/flutter_test.dart';
import 'package:madrasa_platform/models/models.dart';
import 'package:madrasa_platform/quran/quran_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'every IndoPak printed word has one canonical ID and a visible target',
    () async {
      await QuranData.load();
      const layout = MushafLayout.indopak15;
      expect(QuranData.availablePagesFor(layout), hasLength(610));
      expect(QuranData.pageAspectRatio(3, layout), closeTo(255 / 410, 1e-12));
      expect(QuranData.surahsFor(layout), hasLength(114));
      final seen = <String>{};
      for (final number in QuranData.availablePagesFor(layout)) {
        final page = await QuranData.page(number, layout);
        final edge = Offset.zero & page.size;
        for (final word in page.words) {
          if (!seen.add(word.id) ||
              QuranData.pageOf(word.id, layout) != number ||
              QuranData.pageOf(word.id, MushafLayout.madani15) == 0 ||
              word.box.isEmpty ||
              edge.intersect(word.box) != word.box) {
            fail(
              'Invalid word target ${word.id} on IndoPak page $number: ${word.box}',
            );
          }
        }
      }
      final joined = (await QuranData.page(450, layout)).words;
      final first = joined.singleWhere((word) => word.id == '37:130:3');
      final second = joined.singleWhere((word) => word.id == '37:130:4');
      expect(first.line, second.line);
      expect(first.box.contains(second.box.center), isFalse);
      expect(second.box.contains(first.box.center), isFalse);
      for (final id in ['15:7:1', '72:16:1']) {
        final page = await QuranData.page(QuranData.pageOf(id, layout), layout);
        expect(
          page.words.singleWhere((word) => word.id == id).text,
          contains(' '),
        );
      }
      expect(seen, hasLength(77432));
      expect(QuranData.pageOf('114:6:3', layout), 610);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
