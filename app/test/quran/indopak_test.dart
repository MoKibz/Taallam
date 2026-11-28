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
              !edge.contains(word.box.center)) {
            fail(
              'Invalid word target ${word.id} on IndoPak page $number: ${word.box}',
            );
          }
        }
      }
      expect(seen, hasLength(77432));
      expect(QuranData.pageOf('114:6:3', layout), 610);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
