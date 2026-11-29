import 'reader_marker_colors.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme.dart';
import '../core/side_notice.dart';

import '../l10n/app_localizations.dart';
import 'quran_page.dart';
import 'continuous_reader.dart';
import 'reflow_quran_page.dart';
import '../l10n/reader_display_strings.dart';
import 'foundation_page.dart';
import 'references.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    this.page = 1,
    this.wordId,
    this.rangeEnd,
    this.onLayoutChanged,
    this.title,
    this.highlights = const {},
    this.initialVerse,
    this.showPagePicker = false,
    this.layout = MushafLayout.madani15,
    this.onSaveRecord,
    this.markDetails = const {},
  });
  final int page;
  final String? wordId, rangeEnd;
  final Future<void> Function(MushafLayout)? onLayoutChanged;
  final String? title, initialVerse;
  final bool showPagePicker;
  final Map<String, WordHighlight> highlights;
  final Map<String, List<String>> markDetails;
  final MushafLayout layout;
  final Future<bool> Function()? onSaveRecord;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final Future<void> _ready = QuranData.load();
  var _viewport = GlobalKey<ContinuousQuranPagesState>();
  late MushafLayout _layout = widget.layout;
  bool _savingLayout = false;
  late int _page = widget.page;
  bool _english = false;
  bool _zoomed = false, _flowing = false;
  double _fontScale = 1;
  void _step(int direction) {
    HapticFeedback.selectionClick();
    _wake();
    if (_flowing) {
      setState(
        () => _fontScale = (_fontScale + direction * .25).clamp(.75, 3.0),
      );
    } else {
      _viewport.currentState?.stepZoom(direction);
    }
  }

  void _turn(int step) {
    _wake();
    final pages = QuranData.availablePagesFor(_layout);
    final index = pages.indexOf(_page) + step;
    if (index >= 0 && index < pages.length) _go(pages[index]);
  }

  late String? _verse = widget.initialVerse;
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
    if (MediaQuery.accessibleNavigationOf(context) ||
        Theme.of(context).platform == TargetPlatform.macOS ||
        widget.showPagePicker) {
      return;
    }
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
    super.dispose();
  }

  void _go(int number) {
    if (!QuranData.availablePagesFor(_layout).contains(number)) return;
    if (_viewport.currentState case final viewport?) {
      viewport.go(number);
    } else {
      setState(() {
        _page = number;
        _verse = null;
      });
    }
  }

  Future<void> _chooseEdition() async {
    final l = AppLocalizations.of(context)!;
    final selected = await showMadrasaSheet<MushafLayout>(
      context: context,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final flowing in [false, true])
                ListTile(
                  leading: Icon(
                    flowing ? LucideIcons.wrapText : LucideIcons.bookOpen,
                  ),
                  title: Text(
                    flowing
                        ? ReaderDisplayStrings.of(sheet).flowing
                        : ReaderDisplayStrings.of(sheet).printed,
                  ),
                  selected: flowing == _flowing,
                  trailing: flowing == _flowing
                      ? const Icon(LucideIcons.check)
                      : null,
                  onTap: () {
                    Navigator.pop(sheet);
                    if (_flowing != flowing) {
                      setState(() {
                        _flowing = flowing;
                        _zoomed = false;
                      });
                    }
                    _wake();
                  },
                ),
              ListTile(
                leading: const Icon(Icons.brush_outlined),
                title: Text(ReaderDisplayStrings.of(sheet).markers),
                onTap: () => chooseReaderMarkers(sheet),
              ),
              const Divider(),
              for (final item in [
                MushafLayout.madani15,
                MushafLayout.indopak15,
              ])
                if (QuranData.availablePagesFor(item).isNotEmpty)
                  ListTile(
                    title: Text(
                      item == MushafLayout.madani15 ? l.madani15 : l.indopak15,
                    ),
                    selected: item == _layout,
                    trailing: item == _layout
                        ? const Icon(LucideIcons.check)
                        : null,
                    onTap: () => Navigator.pop(sheet, item),
                  ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selected == null || selected == _layout || _savingLayout) {
      return;
    }
    setState(() => _savingLayout = true);
    try {
      final pages = QuranData.availablePagesFor(selected);
      final selectedVerse = _verse;
      String? anchor = widget.wordId;
      if (QuranData.availablePagesFor(_layout).contains(_page)) {
        final current = await QuranData.page(_page, _layout);
        if (!current.words.any((word) => word.id == anchor)) anchor = null;
        if (selectedVerse != null) {
          anchor =
              current.words
                  .where((w) => w.verse == selectedVerse)
                  .firstOrNull
                  ?.id ??
              anchor;
        }
        anchor ??= current.words.firstOrNull?.id;
      }
      final destination = anchor == null
          ? pages.first
          : QuranData.pageOf(anchor, selected);
      if (!pages.contains(destination)) {
        throw StateError('Missing edition page');
      }
      await widget.onLayoutChanged?.call(selected);
      if (!mounted) return;
      setState(() {
        _layout = selected;
        _page = destination;
        _verse = selectedVerse;
        _zoomed = false;
        _viewport = GlobalKey<ContinuousQuranPagesState>();
      });
      _wake();
    } catch (_) {
      if (mounted) showSideNotice(context, l.failedAction);
    } finally {
      if (mounted) setState(() => _savingLayout = false);
    }
  }

  Future<void> _choosePage() async {
    final pages = QuranData.availablePagesFor(_layout);
    final l = AppLocalizations.of(context)!;
    final result = await showMadrasaSheet<int>(
      context: context,
      builder: (sheet) =>
          _PageChoices(pages: pages, selected: _page, label: l.pageNumber),
    );
    if (mounted && result != null) {
      _wake();
      _go(result);
    }
  }

  Future<void> _chooseMarkedPage(List<int> pages) async {
    final l = AppLocalizations.of(context)!;
    final groups = <int, Set<String>>{};
    for (final entry in widget.highlights.entries) {
      if (entry.value != WordHighlight.mistake &&
          entry.value != WordHighlight.repeated) {
        continue;
      }
      final page = QuranData.pageOf(entry.key, _layout);
      if (pages.contains(page)) {
        final detail = widget.markDetails[entry.key] ?? const [];
        (groups[page] ??= {}).add(
          [verseReference(l, entry.key), ...detail].join(' · '),
        );
      }
    }
    final ordered = groups.keys.toList()..sort();
    final selected = await showMadrasaSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: .65,
          child: ListView(
            children: [
              ListTile(title: Text(l.markHistory)),
              for (final page in ordered)
                ListTile(
                  leading: const Icon(LucideIcons.bookMarked),
                  title: Text(l.pageNumber(page)),
                  subtitle: Text(groups[page]!.join('\n')),
                  selected: page == _page,
                  onTap: () => Navigator.pop(sheet, page),
                ),
            ],
          ),
        ),
      ),
    );
    if (mounted && selected != null) _go(selected);
  }

  bool _savingRecord = false;
  Future<void> _saveRecord() async {
    setState(() => _savingRecord = true);
    try {
      final saved = await widget.onSaveRecord!();
      if (mounted && saved) {
        showSideNotice(context, ReaderDisplayStrings.of(context).recordSaved);
      }
    } catch (_) {
      if (mounted) {
        showSideNotice(
          context,
          ReaderDisplayStrings.of(context).recordUnavailable,
        );
      }
    } finally {
      if (mounted) setState(() => _savingRecord = false);
    }
  }

  Future<void> _chooseSurah() async {
    final pages = QuranData.availablePagesFor(_layout).toSet();
    final choice = await showMadrasaSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SurahChoices(
        surahs: [
          for (final surah in QuranData.surahsFor(_layout))
            if (pages.contains(surah.firstPage)) surah,
        ],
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
          final pages = QuranData.availablePagesFor(_layout);
          final index = pages.indexOf(_page);
          final wide =
              MediaQuery.sizeOf(context).width >= 720 &&
              MediaQuery.sizeOf(context).aspectRatio > 1.05;
          return CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                  _turn(1),
              const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                  _turn(-1),
              const SingleActivator(LogicalKeyboardKey.pageDown): () =>
                  _turn(1),
              const SingleActivator(LogicalKeyboardKey.pageUp): () => _turn(-1),
            },
            child: Focus(
              autofocus: true,
              child: SafeArea(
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
                                  future: index >= 0
                                      ? QuranData.page(_page, _layout)
                                      : null,
                                  builder: (context, s) {
                                    final word = s.data?.words.firstOrNull;
                                    final number = int.tryParse(
                                      word?.id.split(':').first ?? '',
                                    );
                                    final title = QuranData.surahsFor(_layout)
                                        .where(
                                          (chapter) => chapter.number == number,
                                        )
                                        .firstOrNull
                                        ?.name;
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          widget.title ??
                                              title ??
                                              labels.quranReader,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                        if (widget.showPagePicker && index >= 0)
                                          TextButton.icon(
                                            key: const ValueKey(
                                              'marks-page-picker',
                                            ),
                                            iconAlignment: IconAlignment.end,
                                            icon: const Icon(
                                              LucideIcons.chevronDown,
                                              size: 16,
                                            ),
                                            label: Text(
                                              labels.pageNumber(_page),
                                            ),
                                            onPressed: _choosePage,
                                          )
                                        else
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
                              tooltip: _layout == MushafLayout.madani15
                                  ? labels.madani15
                                  : labels.indopak15,
                              icon: const Icon(LucideIcons.layers2),
                              onPressed: _savingLayout ? null : _chooseEdition,
                            ),
                            if (widget.highlights.values.any(
                              (value) =>
                                  value == WordHighlight.mistake ||
                                  value == WordHighlight.repeated,
                            ))
                              IconButton(
                                tooltip: labels.markHistory,
                                icon: const Icon(LucideIcons.bookMarked),
                                onPressed: () => _chooseMarkedPage(pages),
                              ),
                            if (widget.onSaveRecord != null)
                              IconButton(
                                tooltip: ReaderDisplayStrings.of(
                                  context,
                                ).saveRecord,
                                icon: const Icon(LucideIcons.download),
                                onPressed: _savingRecord ? null : _saveRecord,
                              ),
                            IconButton(
                              tooltip: labels.quranJump,
                              icon: const Icon(LucideIcons.bookOpen),
                              onPressed: _chooseSurah,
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
                                  ? Center(
                                      child: Text(labels.quranPageUnavailable),
                                    )
                                  : _flowing
                                  ? ReflowQuranPage(
                                      page: _page,
                                      layout: _layout,
                                      fontScale: _fontScale,
                                      initialWord: widget.wordId,
                                      rangeStart: widget.wordId,
                                      rangeEnd: widget.rangeEnd,
                                      highlightedVerse: _verse,
                                      highlights: {
                                        ?widget.wordId: WordHighlight.start,
                                        ...widget.highlights,
                                      },
                                      onPageTurn: _turn,
                                      onFontScaleChanged: (v) =>
                                          setState(() => _fontScale = v),
                                    )
                                  : ContinuousQuranPages(
                                      key: _viewport,
                                      pages: pages,
                                      initialPage: _page,
                                      layout: _layout,
                                      wordId: widget.wordId,
                                      rangeEnd: widget.rangeEnd,
                                      highlights: widget.highlights,
                                      highlightedVerse: _verse,
                                      fitWidth: !wide,
                                      onPageChanged: (number) {
                                        if (_page != number) {
                                          setState(() {
                                            _page = number;
                                            _verse = null;
                                          });
                                        }
                                      },
                                      onZoomChanged: (value) {
                                        if (_zoomed != value) {
                                          setState(() => _zoomed = value);
                                        }
                                      },
                                    ),
                            ),
                            if (_english && index >= 0)
                              Flexible(
                                flex: 1,
                                child: ColoredBox(
                                  color: context.colors.surface,
                                  child: _Translations(
                                    key: ValueKey((_page, _layout)),
                                    layout: _layout,
                                    page: _page,
                                    selected: _verse,
                                    onSelect: (verse) => setState(
                                      () => _verse = _verse == verse
                                          ? null
                                          : verse,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      _chrome(
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 490),
                            child: Row(
                              textDirection: TextDirection.ltr,
                              children: [
                                IconButton(
                                  tooltip: labels.quranPreviousPage,
                                  onPressed: index > 0 ? () => _turn(-1) : null,
                                  icon: const Icon(
                                    LucideIcons.chevronLeftDir,
                                    textDirection: TextDirection.ltr,
                                  ),
                                ),
                                Expanded(
                                  child: Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      IconButton(
                                        tooltip: ReaderDisplayStrings.of(
                                          context,
                                        ).smaller,
                                        onPressed: () => _step(-1),
                                        icon: const Icon(LucideIcons.zoomOut),
                                      ),
                                      IconButton(
                                        tooltip: labels.quranZoomIn,
                                        onPressed: () => _step(1),
                                        icon: const Icon(LucideIcons.zoomIn),
                                      ),
                                      IconButton(
                                        tooltip: labels.quranZoomOut,
                                        onPressed:
                                            !_zoomed &&
                                                (!_flowing || _fontScale == 1)
                                            ? null
                                            : () {
                                                if (_flowing) {
                                                  setState(
                                                    () => _fontScale = 1,
                                                  );
                                                } else {
                                                  _viewport.currentState
                                                      ?.fitPage();
                                                }
                                              },
                                        icon: const Icon(LucideIcons.scan),
                                      ),
                                      if (MediaQuery.sizeOf(context).width <
                                          375)
                                        IconButton(
                                          tooltip:
                                              labels.quranEnglishTranslation,
                                          icon: const Icon(
                                            LucideIcons.languages,
                                          ),
                                          isSelected: _english,
                                          onPressed: () => setState(() {
                                            _english = !_english;
                                            _verse = null;
                                          }),
                                        )
                                      else
                                        Tooltip(
                                          message:
                                              labels.quranEnglishTranslation,
                                          child: OutlinedButton.icon(
                                            onPressed: () => setState(() {
                                              _english = !_english;
                                              _verse = null;
                                            }),
                                            icon: const Icon(
                                              LucideIcons.languages,
                                            ),
                                            label: Text(labels.familyEnglish),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: labels.quranNextPage,
                                  onPressed:
                                      index >= 0 && index + 1 < pages.length
                                      ? () => _turn(1)
                                      : null,
                                  icon: const Icon(
                                    LucideIcons.chevronRightDir,
                                    textDirection: TextDirection.ltr,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SurahChoices extends StatefulWidget {
  const _SurahChoices({required this.surahs});
  final List<QuranSurah> surahs;

  @override
  State<_SurahChoices> createState() => _SurahChoicesState();
}

class _SurahChoicesState extends State<_SurahChoices> {
  String query = '';
  String normalized(String value) => value
      .toLowerCase()
      .replaceAllMapped(RegExp(r'[٠-٩۰-۹]'), (digit) {
        final code = digit[0]!.codeUnitAt(0);
        return (code - (code >= 0x06f0 ? 0x06f0 : 0x0660)).toString();
      })
      .replaceAll(RegExp(r"[\s’'‐–-]+"), '');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final numeric = int.tryParse(query);
    final filtered = widget.surahs
        .where(
          (surah) => numeric != null
              ? surah.number == numeric
              : normalized(surah.name).contains(query),
        )
        .toList();
    return SafeArea(
      child: FractionallySizedBox(
        heightFactor: .75,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: MadrasaSpace.lg),
          child: Column(
            children: [
              Text(
                l.quranChooseSurah,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: MadrasaSpace.sm),
              TextField(
                decoration: InputDecoration(
                  labelText: ReaderDisplayStrings.of(context).searchSurah,
                  prefixIcon: const Icon(LucideIcons.search),
                ),
                onChanged: (value) => setState(() => query = normalized(value)),
              ),
              const SizedBox(height: MadrasaSpace.sm),
              Expanded(
                child: filtered.isEmpty
                    ? Center(child: Text(l.empty))
                    : ListView.builder(
                        key: ValueKey(query),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final surah = filtered[index];
                          return ListTile(
                            title: Text('${surah.number}. ${surah.name}'),
                            trailing: Text(l.quranPageLabel(surah.firstPage)),
                            onTap: () =>
                                Navigator.pop(context, surah.firstPage),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageChoices extends StatefulWidget {
  const _PageChoices({
    required this.pages,
    required this.selected,
    required this.label,
  });
  final List<int> pages;
  final int selected;
  final String Function(int) label;
  @override
  State<_PageChoices> createState() => _PageChoicesState();
}

class _PageChoicesState extends State<_PageChoices> {
  static const rowHeight = 52.0;
  late final controller = ScrollController(
    initialScrollOffset:
        (widget.pages.indexOf(widget.selected) - 2).clamp(
          0,
          widget.pages.length - 1,
        ) *
        rowHeight,
  );
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView.builder(
    controller: controller,
    itemExtent: rowHeight,
    itemCount: widget.pages.length,
    itemBuilder: (_, index) => ListTile(
      title: Text(widget.label(widget.pages[index])),
      selected: widget.pages[index] == widget.selected,
      onTap: () => Navigator.pop(context, widget.pages[index]),
    ),
  );
}

class _Translations extends StatefulWidget {
  const _Translations({
    super.key,
    required this.layout,
    required this.page,
    required this.selected,
    required this.onSelect,
  });
  final int page;
  final String? selected;
  final ValueChanged<String> onSelect;
  final MushafLayout layout;
  @override
  State<_Translations> createState() => _TranslationsState();
}

class _TranslationsState extends State<_Translations> {
  late final printed = QuranData.page(widget.page, widget.layout);
  late final sources = printed.then((page) async {
    final numbers = page.words
        .map((word) => QuranData.pageOf(word.id, MushafLayout.madani15))
        .where((p) => p > 0)
        .toSet();
    final responses = await Future.wait(numbers.map(FoundationPage.read));
    return <String, dynamic>{
      for (final source in responses)
        ...Map<String, dynamic>.from(
          source['translations'] as Map? ?? const {},
        ),
    };
  });

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context)!;
    return FutureBuilder<PrintedPage>(
      future: printed,
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.number != widget.page) {
          return const SizedBox.shrink();
        }
        final verses = snapshot.requireData.words.map((w) => w.verse).toSet();
        return FutureBuilder<Map<String, dynamic>>(
          future: sources,
          builder: (context, remote) {
            final translations = remote.data ?? const {};
            final complete = verses.every((v) => translations[v] is String);
            return ListView(
              key: PageStorageKey(('translation', widget.page, widget.layout)),
              children: [
                for (final verse in verses)
                  ListTile(
                    selected: verse == widget.selected,
                    onTap: () => widget.onSelect(verse),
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
