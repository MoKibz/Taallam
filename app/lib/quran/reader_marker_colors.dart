import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/side_notice.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../l10n/reader_display_strings.dart';

enum MarkerPalette { yellowRed, greenRed, redYellow }

const _key = 'reader.markerPalette';
final _preference = ValueNotifier(MarkerPalette.yellowRed);

class ReaderMarkerColors
    extends InheritedNotifier<ValueNotifier<MarkerPalette>> {
  ReaderMarkerColors({super.key, required super.child})
    : super(notifier: _preference);

  static ({Color start, Color end, Color mistake}) of(BuildContext context) {
    final palette =
        context
            .dependOnInheritedWidgetOfExactType<ReaderMarkerColors>()
            ?.notifier
            ?.value ??
        _preference.value;
    const yellow = Color(0xffecc441),
        red = Color(0xffe35a60),
        green = Color(0xff60b47b);
    return (
      start: switch (palette) {
        MarkerPalette.greenRed => green,
        MarkerPalette.redYellow => red,
        _ => yellow,
      },
      end: palette == MarkerPalette.redYellow ? yellow : red,
      mistake: const Color(0xffad775e),
    );
  }

  static Future<void> load() async {
    final store = await SharedPreferences.getInstance();
    _preference.value =
        MarkerPalette.values
            .where((p) => p.name == store.getString(_key))
            .firstOrNull ??
        MarkerPalette.yellowRed;
  }
}

Future<void> chooseReaderMarkers(BuildContext context) async {
  final labels = ReaderDisplayStrings.of(context);
  final selected = await showMadrasaSheet<MarkerPalette>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(title: Text(labels.markers)),
          for (final palette in MarkerPalette.values)
            ListTile(
              title: Text(switch (palette) {
                MarkerPalette.yellowRed => labels.yellowRed,
                MarkerPalette.greenRed => labels.greenRed,
                MarkerPalette.redYellow => labels.redYellow,
              }),
              trailing: palette == _preference.value
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.pop(sheet, palette),
            ),
        ],
      ),
    ),
  );
  if (selected == null) return;
  try {
    final stored = await SharedPreferences.getInstance();
    if (!await stored.setString(_key, selected.name)) {
      throw StateError('Marker preference unavailable');
    }
    _preference.value = selected;
  } catch (_) {
    if (context.mounted) {
      showSideNotice(context, AppLocalizations.of(context)!.failedAction);
    }
  }
}
