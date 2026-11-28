import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme.dart';

import '../l10n/app_localizations.dart';
import 'quran_page.dart';
import 'foundation_page.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    this.page = 1,
    this.wordId,
    this.layout = MushafLayout.madani15,
  });
  final int page;
  final String? wordId;
  final MushafLayout layout;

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
  int? _swipePointer;
  Offset _swipeStart = Offset.zero;
  final _down = <int>{};

  void _pagePointerDown(PointerDownEvent event) {
    _down.add(event.pointer);
    _swipePointer = !_zoomed && _down.length == 1 ? event.pointer : null;
    _swipeStart = event.position;
  }

  void _pagePointerUp(PointerUpEvent event) {
    _down.remove(event.pointer);
    if (event.pointer != _swipePointer || _zoomed) return;
    _swipePointer = null;
    final delta = event.position - _swipeStart;
    if (delta.dx.abs() < 60 || delta.dy.abs() * 1.5 >= delta.dx.abs()) return;
    final pages = QuranData.availablePages;
    final forward = Directionality.of(context) == TextDirection.ltr
        ? delta.dx > 0
        : delta.dx < 0;
    final index = pages.indexOf(_page) + (forward ? 1 : -1);
    if (index >= 0 && index < pages.length) _go(pages[index]);
  }

  bool _visible = true;
  Timer? _idle;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _wake();
  }

  void _wake() {
    if (!_visible) setState(() => _visible = true);
    _idle?.cancel();
    if (MediaQuery.accessibleNavigationOf(context)) return;
    _idle = Timer(MadrasaMotion.chromeTimeout, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  Widget _chrome(Widget child) => ExcludeSemantics(
    excluding: !_visible,
    child: IgnorePointer(
      ignoring: !_visible,
      child: TweenAnimationBuilder<double>(
        duration: MadrasaMotion.standard,
        curve: MadrasaMotion.standardCurve,
        tween: Tween(end: _visible ? 1 : 0),
        builder: (context, value, child) =>
            Opacity(opacity: value, child: child),
        child: child,
      ),
    ),
  );

  @override
  void dispose() {
    _idle?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _go(int number) {
    final position = QuranData.availablePages.indexOf(number);
    if (position < 0) return;
    if (_controller?.hasClients ?? false) {
      if ((_controller!.page!.round() - position).abs() == 1 &&
          !MediaQuery.disableAnimationsOf(context)) {
        _controller!.animateToPage(
          position,
          duration: MadrasaMotion.pageTurn,
          curve: MadrasaMotion.standardCurve,
        );
      } else {
        _controller!.jumpToPage(position);
      }
    } else {
      setState(() {
        _page = number;
        _verse = null;
      });
    }
  }

  Future<void> _chooseSurah() async {
    final labels = AppLocalizations.of(context)!;
    final choice = await showMadrasaSheet<int>(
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
    if (mounted) {
      _wake();
      if (choice != null) _go(choice);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: context.colors.quranPage,
      body: FutureBuilder<void>(
        future: _ready,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text(labels.unavailable));
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final pages = QuranData.availablePages;
          final index = pages.indexOf(_page);
          final wide =
              MediaQuery.sizeOf(context).width >= 720 &&
              MediaQuery.sizeOf(context).aspectRatio > 1.05;
          return SafeArea(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => _wake(),
              child: Column(
                children: [
                  _chrome(
                    Row(
                      children: [
                        if (Navigator.canPop(context)) const BackButton(),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: MadrasaSpace.lg,
                            ),
                            child: FutureBuilder<PrintedPage>(
                              future: index >= 0 ? QuranData.page(_page) : null,
                              builder: (context, s) {
                                final word = s.data?.words.firstOrNull;
                                final number = int.tryParse(
                                  word?.id.split(':').first ?? '',
                                );
                                final title = QuranData.surahs
                                    .where(
                                      (chapter) => chapter.number == number,
                                    )
                                    .firstOrNull
                                    ?.name;
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title ?? labels.quranReader,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    Text(
                                      labels.quranPageLabel(_page),
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: labels.quranJump,
                          icon: const Icon(LucideIcons.bookOpen),
                          onPressed: _chooseSurah,
                        ),
                        IconButton(
                          tooltip: _zoomed
                              ? labels.quranZoomOut
                              : labels.quranZoomIn,
                          icon: Icon(
                            _zoomed ? LucideIcons.zoomOut : LucideIcons.zoomIn,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setState(() => _zoomed = !_zoomed);
                          },
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Flex(
                      direction: wide ? Axis.horizontal : Axis.vertical,
                      children: [
                        Expanded(
                          child: index == -1
                              ? Center(child: Text(labels.quranPageUnavailable))
                              : Listener(
                                  onPointerDown: _pagePointerDown,
                                  onPointerUp: _pagePointerUp,
                                  onPointerCancel: (event) {
                                    _down.remove(event.pointer);
                                    _swipePointer = null;
                                  },
                                  child: PageView.builder(
                                    controller: _controller ??= PageController(
                                      initialPage: index,
                                    ),
                                    reverse:
                                        Directionality.of(context) ==
                                        TextDirection.ltr,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: pages.length,
                                    onPageChanged: (i) => setState(() {
                                      _zoomed = false;
                                      _page = pages[i];
                                      _verse = null;
                                    }),
                                    itemBuilder: (context, i) {
                                      return QuranPage(
                                        page: pages[i],
                                        layout: widget.layout,
                                        fitWidth: _english && !wide,
                                        enlarged: pages[i] == _page && _zoomed,
                                        onZoomChanged: (zoomed) {
                                          if (pages[i] == _page &&
                                              _zoomed != zoomed) {
                                            setState(() => _zoomed = zoomed);
                                          }
                                        },
                                        highlights: {
                                          if (widget.wordId != null)
                                            widget.wordId!: WordHighlight.start,
                                        },
                                        highlightedVerse: _verse,
                                      );
                                    },
                                  ),
                                ),
                        ),
                        if (_english && index >= 0)
                          Flexible(
                            flex: 1,
                            child: ColoredBox(
                              color: context.colors.surface,
                              child: _Translations(
                                page: _page,
                                selected: _verse,
                                onSelect: (verse) => setState(
                                  () => _verse = _verse == verse ? null : verse,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _chrome(
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: labels.quranNextPage,
                          onPressed: index >= 0 && index + 1 < pages.length
                              ? () => _go(pages[index + 1])
                              : null,
                          icon: const Icon(
                            LucideIcons.chevronLeftDir,
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                        Tooltip(
                          message: labels.quranEnglishTranslation,
                          child: OutlinedButton.icon(
                            onPressed: () => setState(() {
                              _english = !_english;
                              _verse = null;
                            }),
                            icon: const Icon(LucideIcons.languages),
                            label: Text(labels.familyEnglish),
                          ),
                        ),
                        IconButton(
                          tooltip: labels.quranPreviousPage,
                          onPressed: index > 0
                              ? () => _go(pages[index - 1])
                              : null,
                          icon: const Icon(
                            LucideIcons.chevronRightDir,
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    title: Text(
                      labels.quranVerseLabel(verse),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: context.colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      complete
                          ? translations[verse] as String
                          : QuranData.translationForVerse(verse),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 19,
                        height: 1.55,
                        color: context.colors.ink,
                      ),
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
