import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../quran/quran_data.dart';
import 'follow_client.dart';

/// The pupil reads a page aloud and the words light up as they are heard.
/// Words are drawn from the licensed page files by word ID; the server only
/// says which positions it heard.
class FollowReadingScreen extends StatefulWidget {
  const FollowReadingScreen({super.key, required this.page});
  final int page;
  @override
  State<FollowReadingScreen> createState() => _FollowReadingScreenState();
}

class _FollowReadingScreenState extends State<FollowReadingScreen> {
  final client = FollowClient();
  late int page = widget.page;
  Map<String, List<QuranWord>> verses = const {};

  @override
  void initState() {
    super.initState();
    open(page);
  }

  @override
  void dispose() {
    client.dispose();
    super.dispose();
  }

  Future<void> open(int number) async {
    await QuranData.load();
    final pages = QuranData.availablePagesFor(MushafLayout.madani15);
    // An ayah can run over a page edge, so its words may sit on a neighbour.
    final near = [number - 1, number, number + 1].where(pages.contains);
    // One at a time: a cached page comes back as a SynchronousFuture, which
    // Future.wait cannot take.
    final loaded = [for (final n in near) await QuranData.page(n)];
    final byVerse = <String, List<QuranWord>>{};
    for (final printed in loaded) {
      for (final word in printed.words) {
        (byVerse[word.verse] ??= []).add(word);
      }
    }
    if (!mounted) return;
    setState(() {
      page = number;
      verses = byVerse;
    });
    await client.open(number);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = context.colors;
    final pages = QuranData.availablePagesFor(MushafLayout.madani15);
    return Scaffold(
      backgroundColor: colors.quranPage,
      appBar: AppBar(
        title: Text(l.followTitle),
        actions: [
          IconButton(
            tooltip: l.followPreviousPage,
            onPressed: pages.contains(page - 1) ? () => open(page - 1) : null,
            icon: const Icon(LucideIcons.chevronLeft),
          ),
          Center(child: Text(l.followPage(page))),
          IconButton(
            tooltip: l.followNextPage,
            onPressed: pages.contains(page + 1) ? () => open(page + 1) : null,
            icon: const Icon(LucideIcons.chevronRight),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: ListenableBuilder(
                  listenable: Listenable.merge([
                    client.layout,
                    client.progress,
                  ]),
                  builder: (context, _) => _words(colors),
                ),
              ),
            ),
            ValueListenableBuilder(
              valueListenable: client.state,
              builder: (context, state, _) => _controls(l, colors, state),
            ),
          ],
        ),
      ),
    );
  }

  Widget _words(MadrasaColors colors) {
    final progress = client.progress.value;
    final children = <Widget>[];
    for (final ayah in client.layout.value) {
      final words = verses['${ayah.surah}:${ayah.ayah}'] ?? const [];
      // If the server splits this ayah differently, do not guess: leave it
      // unmarked rather than light up the wrong word.
      final followed = words.length == ayah.count;
      for (var i = 0; i < words.length; i++) {
        final at = ayah.offset + i;
        final color = !followed
            ? colors.ink3
            : progress.heard.contains(at)
            ? colors.accent
            : progress.skipped.contains(at)
            ? colors.mark
            : colors.ink;
        children.add(
          Text(
            words[i].text,
            key: ValueKey(words[i].id),
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontSize: 30,
              height: 1.75,
              color: color,
              decoration: followed && at == progress.cursor
                  ? TextDecoration.underline
                  : null,
              decorationColor: colors.accent,
            ),
          ),
        );
      }
      children.add(
        Text(
          '${ayah.ayah}',
          style: TextStyle(fontSize: 13, color: colors.ink3),
        ),
      );
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: children,
        ),
      ),
    );
  }

  Widget _controls(
    AppLocalizations l,
    MadrasaColors colors,
    FollowState state,
  ) {
    final listening = state == FollowState.listening;
    final status = switch (state) {
      FollowState.connecting => l.followConnecting,
      FollowState.ready => l.followReady,
      FollowState.listening => l.followListening,
      FollowState.microphoneOff => l.followMicrophoneOff,
      FollowState.unavailable => l.followUnavailable,
    };
    return Container(
      color: colors.surface,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(status, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            l.followNote,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: colors.ink2),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(100, 56),
                    backgroundColor: listening ? colors.mark : colors.accent,
                    foregroundColor: colors.onAccent,
                  ),
                  onPressed: switch (state) {
                    FollowState.listening => client.stop,
                    FollowState.ready ||
                    FollowState.microphoneOff => client.start,
                    FollowState.unavailable => () => open(page),
                    FollowState.connecting => null,
                  },
                  icon: Icon(listening ? LucideIcons.square : LucideIcons.mic),
                  label: Text(
                    listening
                        ? l.followStop
                        : state == FollowState.unavailable
                        ? l.retry
                        : l.followStart,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(80, 56)),
                onPressed: client.startAgain,
                child: Text(l.followStartAgain),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
