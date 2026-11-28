import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../l10n/wrap_strings.dart';
import '../profile/student_progress.dart' show compareWordIds;
import '../quran/quran_page.dart';
import '../quran/references.dart';

class HomeworkPassagePicker extends StatefulWidget {
  const HomeworkPassagePicker({
    super.key,
    required this.layout,
    required this.page,
    this.first,
    this.last,
  });
  final MushafLayout layout;
  final int page;
  final String? first, last;
  @override
  State<HomeworkPassagePicker> createState() => _Picker();
}

class _Picker extends State<HomeworkPassagePicker> {
  late int page = widget.first == null
      ? widget.page
      : QuranData.pageOf(widget.first!, widget.layout);
  late String? first = widget.first, last = widget.last;
  bool waitingForEnd = false;
  void range(String a, String b) => setState(() {
    final forwards = compareWordIds(a, b) <= 0;
    first = forwards ? a : b;
    last = forwards ? b : a;
    waitingForEnd = false;
  });
  void tap(String word) {
    if (waitingForEnd && first != null) {
      range(first!, word);
      return;
    }
    setState(() {
      first = word;
      last = word;
      waitingForEnd = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!, words = WrapStrings.of(context);
    final pages = QuranData.availablePagesFor(widget.layout),
        index = pages.indexOf(page);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 690, maxHeight: 820),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 6, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      words.choose,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  CloseButton(onPressed: () => Navigator.pop(context)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(waitingForEnd ? words.last : words.first),
            ),
            DropdownButton<int>(
              hint: Text(l.quranJump),
              menuMaxHeight: 340,
              items: [
                for (final surah in QuranData.surahsFor(widget.layout))
                  DropdownMenuItem(
                    value: surah.number,
                    child: Text(surah.name),
                  ),
              ],
              onChanged: (number) {
                if (number != null) {
                  setState(
                    () => page = QuranData.surahsFor(
                      widget.layout,
                    ).firstWhere((s) => s.number == number).firstPage,
                  );
                }
              },
            ),
            Expanded(
              child: QuranPage(
                page: page,
                layout: widget.layout,
                rangeStart: first,
                rangeEnd: last,
                onWordTap: tap,
                onRangePicked: range,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              textDirection: TextDirection.ltr,
              children: [
                IconButton(
                  tooltip: l.quranPreviousPage,
                  onPressed: index > 0
                      ? () => setState(() => page = pages[index - 1])
                      : null,
                  icon: const Icon(LucideIcons.chevronLeft),
                ),
                Text(l.pageNumber(page)),
                IconButton(
                  tooltip: l.quranNextPage,
                  onPressed: index >= 0 && index < pages.length - 1
                      ? () => setState(() => page = pages[index + 1])
                      : null,
                  icon: const Icon(LucideIcons.chevronRight),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (first != null && last != null)
                    Text(rangeReference(l, first!, last!)),
                  FilledButton(
                    onPressed: first == null || last == null
                        ? null
                        : () => Navigator.pop(context, (first!, last!)),
                    child: Text(words.use),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
