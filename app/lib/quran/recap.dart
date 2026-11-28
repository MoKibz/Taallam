import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/side_notice.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../l10n/recap_strings.dart';
import 'printed_art.dart';
import 'quran_page.dart';
import 'reading_preference.dart';

class RecapLine {
  const RecapLine(this.page, this.words, this.marks, this.repeated);
  final PrintedPage page;
  final List<QuranWord> words;
  final Map<String, int> marks;
  final Set<String> repeated;
  int get number => words.first.line;
}

/// Expand each marked word to its real printed line in the pupil's edition.
/// Two marks on the same line create a single step.
Future<List<RecapLine>> buildRecapLines(
  Map<String, int> marks,
  Set<String> repeated,
  MushafLayout layout,
) async {
  await QuranData.load();
  final pages = {for (final id in marks.keys) QuranData.pageOf(id, layout)}
    ..remove(0);
  final result = <RecapLine>[];
  for (final number in pages.toList()..sort()) {
    final page = await QuranData.page(number, layout);
    final markedLines = {
      for (final w in page.words)
        if (marks.containsKey(w.id)) w.line,
    };
    final lines = <int, List<QuranWord>>{};
    for (final word in page.words) {
      if (markedLines.contains(word.line)) (lines[word.line] ??= []).add(word);
    }
    for (final words in lines.values) {
      result.add(
        RecapLine(
          page,
          words,
          {
            for (final w in words)
              if (marks.containsKey(w.id)) w.id: marks[w.id]!,
          },
          {
            for (final w in words)
              if (repeated.contains(w.id)) w.id,
          },
        ),
      );
    }
  }
  return result;
}

Future<List<RecapLine>> loadPupilRecap(
  String studentId,
  MushafLayout fallback, {
  String? sessionId,
}) async {
  final db = Supabase.instance.client;
  final layout = await preferredReadingEdition(studentId, fallback);
  final counts = <String, int>{}, repeats = <String>{};
  String? cursor;
  // Paginate by UUID so a pupil's older corrections remain reachable.
  while (true) {
    var query = db
        .from('marks')
        .select('id,word_id,sessions!inner(ended_at)')
        .eq('student_id', studentId)
        .not('sessions.ended_at', 'is', null);
    if (sessionId != null) query = query.eq('session_id', sessionId);
    if (cursor != null) query = query.gt('id', cursor);
    final rows = await query.order('id').limit(300);
    for (final row in rows) {
      final id = row['word_id'] as String;
      counts.update(id, (v) => v + 1, ifAbsent: () => 1);
    }
    if (rows.length < 300) break;
    cursor = rows.last['id'] as String;
  }
  if (counts.isEmpty) return [];
  cursor = null;
  while (true) {
    var query = db
        .from('repeated_words')
        .select('word_id')
        .eq('student_id', studentId);
    if (cursor != null) query = query.gt('word_id', cursor);
    final rows = await query.order('word_id').limit(300);
    repeats.addAll(rows.map((row) => row['word_id'] as String));
    if (rows.length < 300) break;
    cursor = rows.last['word_id'] as String;
  }
  return buildRecapLines(counts, repeats, layout);
}

class PupilRecap extends StatefulWidget {
  const PupilRecap({super.key, required this.load});
  final Future<List<RecapLine>> Function() load;
  @override
  State<PupilRecap> createState() => _PupilRecapState();
}

class _PupilRecapState extends State<PupilRecap> {
  late Future<List<RecapLine>> lines = widget.load();
  int step = 0;
  Future<void> listen(String verse) async {
    final parts = verse.split(':');
    try {
      final opened = await launchUrl(
        Uri.https('quran.com', '/${parts[0]}/${parts[1]}'),
        mode: LaunchMode.externalApplication,
      );
      if (!opened) throw StateError('Player unavailable');
    } catch (_) {
      if (mounted) {
        showSideNotice(context, AppLocalizations.of(context)!.failedAction);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = RecapStrings.of(context), l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(text.title)),
      body: SafeArea(
        child: FutureBuilder<List<RecapLine>>(
          future: lines,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    step = 0;
                    lines = widget.load();
                  }),
                  child: Text(l.retry),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final list = snapshot.requireData;
            if (list.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.bookOpen),
                      Text(
                        text.empty,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(text.emptyHint, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              );
            }
            final active = list[step], theme = Theme.of(context).textTheme;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Semantics(
                      liveRegion: true,
                      header: true,
                      child: Text(
                        text.progress(step + 1, list.length),
                        style: theme.headlineSmall,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${l.quranPageLabel(active.page.number)} · ${text.line(active.number)}',
                      style: theme.labelLarge,
                    ),
                    const SizedBox(height: 20),
                    RecapLineArt(
                      key: ValueKey((active.page.number, active.number)),
                      line: active,
                    ),
                    const SizedBox(height: 20),
                    Text(text.instruction, style: theme.bodyLarge),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final verse
                            in active.words.map((w) => w.verse).toSet())
                          OutlinedButton.icon(
                            onPressed: () => listen(verse),
                            icon: const Icon(LucideIcons.volume2, size: 18),
                            label: Text(text.listen(verse)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: step == 0
                              ? null
                              : () => setState(() => step--),
                          child: Text(text.previous),
                        ),
                        FilledButton(
                          onPressed: () => step + 1 < list.length
                              ? setState(() => step++)
                              : Navigator.pop(context),
                          child: Text(
                            step + 1 < list.length ? text.next : text.finish,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Crop original page ink at the line's coordinates, including its verse stops.
/// Both the full-line wash and per-word correction strokes sit under the ink.
class RecapLineArt extends StatelessWidget {
  const RecapLineArt({super.key, required this.line});
  final RecapLine line;
  @override
  Widget build(BuildContext context) {
    final page = line.page, words = line.words;
    final bounds = words
        .map((w) => w.box)
        .reduce((a, b) => a.expandToInclude(b));
    final crop = Rect.fromLTRB(
      0,
      bounds.top - 3,
      page.size.width,
      bounds.bottom + 3,
    ).intersect(Offset.zero & page.size);
    final l = AppLocalizations.of(context)!;
    final aa = words.map((w) => w.text).join(' ');
    return Semantics(
      label: aa,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.quranPage,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
          child: AspectRatio(
            aspectRatio: crop.width / crop.height,
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: crop.width,
                height: crop.height,
                child: ClipRect(
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: QuranWordOverlay(selected: true),
                      ),
                      for (final w in words)
                        if (line.marks.containsKey(w.id))
                          Positioned.fromRect(
                            rect: w.box.shift(Offset(0, -crop.top)),
                            child: Semantics(
                              label:
                                  '${w.text} · ${line.repeated.contains(w.id) ? l.repeatedWords : l.lessonMistake} · ${l.lessonMarkCount(line.marks[w.id]!)}',
                              child: QuranWordOverlay(
                                style: line.repeated.contains(w.id)
                                    ? WordHighlight.repeated
                                    : WordHighlight.mistake,
                              ),
                            ),
                          ),
                      Positioned(
                        left: 0,
                        top: -crop.top,
                        width: page.size.width,
                        height: page.size.height,
                        child: IgnorePointer(
                          child: PrintedArt(
                            page: page.number,
                            layout: page.layout,
                            inkOnly: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
