import 'foundation_page.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'quran_page.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, this.page = 1});
  final int page;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final Future<void> _ready = QuranData.load();
  PageController? _controller;
  late int _page = widget.page;
  bool _english = false;
  bool _zoomed = false;
  String? _verse;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _go(int number) {
    final position = QuranData.availablePages.indexOf(number);
    if (position < 0) return;
    if (_controller?.hasClients ?? false) {
      _controller!.jumpToPage(position);
    } else {
      setState(() {
        _page = number;
        _verse = null;
      });
    }
  }

  Future<void> _chooseSurah() async {
    final labels = AppLocalizations.of(context)!;
    final choice = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          children: [
            Text(
              labels.quranChooseSurah,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final surah in QuranData.surahs)
                    if (QuranData.availablePages.contains(surah.firstPage))
                      ListTile(
                        title: Text('${surah.number}. ${surah.name}'),
                        trailing: Text(labels.quranPageLabel(surah.firstPage)),
                        onTap: () => Navigator.pop(context, surah.firstPage),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (choice != null && mounted) _go(choice);
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(labels.quranReader)),
      body: FutureBuilder<void>(
        future: _ready,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text(labels.unavailable));
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final pages = QuranData.availablePages;
          final index = pages.indexOf(_page);
          return SafeArea(
            child: Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: _chooseSurah,
                      icon: const Icon(Icons.menu_book),
                      label: Text(labels.quranJump),
                    ),
                    IconButton(
                      tooltip: labels.quranEnglishTranslation,
                      isSelected: _english,
                      onPressed: () => setState(() {
                        _english = !_english;
                        _verse = null;
                      }),
                      icon: const Icon(Icons.translate),
                    ),
                    IconButton(
                      tooltip: _zoomed
                          ? labels.quranZoomOut
                          : labels.quranZoomIn,
                      icon: Icon(_zoomed ? Icons.zoom_out : Icons.zoom_in),
                      onPressed: () => setState(() => _zoomed = !_zoomed),
                    ),
                  ],
                ),
                Expanded(
                  child: index == -1
                      ? Center(child: Text(labels.quranPageUnavailable))
                      : PageView.builder(
                          controller: _controller ??= PageController(
                            initialPage: index,
                          ),
                          reverse:
                              Directionality.of(context) == TextDirection.ltr,
                          physics: _zoomed
                              ? const NeverScrollableScrollPhysics()
                              : null,
                          itemCount: pages.length,
                          onPageChanged: (i) => setState(() {
                            _page = pages[i];
                            _verse = null;
                          }),
                          itemBuilder: (context, i) {
                            final page = QuranPage(
                              page: pages[i],
                              layout: MushafLayout.madani15,
                              highlightedVerse: _verse,
                            );
                            if (!_zoomed) return page;
                            return LayoutBuilder(
                              builder: (context, constraints) {
                                final width = constraints.maxWidth * 2;
                                return SingleChildScrollView(
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    reverse: true,
                                    child: SizedBox(width: width, child: page),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
                if (_english && index >= 0)
                  Flexible(
                    flex: 1,
                    child: _Translations(
                      page: _page,
                      selected: _verse,
                      onSelect: (verse) => setState(
                        () => _verse = _verse == verse ? null : verse,
                      ),
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: labels.quranPreviousPage,
                      onPressed: index > 0 ? () => _go(pages[index - 1]) : null,
                      icon: const Icon(Icons.navigate_before),
                    ),
                    Text(labels.quranPageLabel(_page)),
                    IconButton(
                      tooltip: labels.quranNextPage,
                      onPressed: index >= 0 && index + 1 < pages.length
                          ? () => _go(pages[index + 1])
                          : null,
                      icon: const Icon(Icons.navigate_next),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Translations extends StatelessWidget {
  const _Translations({
    required this.page,
    required this.selected,
    required this.onSelect,
  });
  final int page;
  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    return FutureBuilder<PrintedPage>(
      future: QuranData.page(page),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.number != page) {
          return const SizedBox.shrink();
        }
        final verses = snapshot.requireData.words.map((w) => w.verse).toSet();
        return FutureBuilder<Map>(
          key: ValueKey(page),
          future: FoundationPage.read(page),
          builder: (context, remote) {
            final translations =
                remote.data?['translations'] as Map? ?? const {};
            final complete = verses.every((v) => translations[v] is String);
            return ListView(
              key: PageStorageKey('translation-$page'),
              children: [
                for (final verse in verses)
                  ListTile(
                    selected: verse == selected,
                    onTap: () => onSelect(verse),
                    title: Text(labels.quranVerseLabel(verse)),
                    subtitle: Text(
                      complete
                          ? translations[verse] as String
                          : QuranData.translationForVerse(verse),
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    complete
                        ? 'Quran Foundation · Saheeh International'
                        : labels.quranTranslationCredit,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
