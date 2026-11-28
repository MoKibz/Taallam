import '../quran/reader_marker_colors.dart';
import '../l10n/reader_display_strings.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_localizations.dart';
import 'theme.dart';
import 'side_notice.dart';

final beigeAppearance = ValueNotifier<bool>(true);
const _key = 'appearance.taallamBeige';

Future<void> loadAppearance() async {
  try {
    final store = await SharedPreferences.getInstance();
    beigeAppearance.value = store.getBool(_key) ?? true;
    await ReaderMarkerColors.load();
  } on Exception {
    // The default palette is available when the device store is unavailable.
  }
}

Future<void> chooseAppearance(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  final selected = await showMadrasaSheet<bool>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final beige in [true, false])
            ListTile(
              leading: CircleAvatar(
                backgroundColor: beige ? taallamBeige.paper : manuscript.accent,
              ),
              title: Text(beige ? l.appearanceBeige : l.appearanceOriginal),
              trailing: beigeAppearance.value == beige
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.pop(sheet, beige),
            ),
          ListTile(
            leading: const Icon(Icons.brush_outlined),
            title: Text(ReaderDisplayStrings.of(sheet).markers),
            onTap: () => chooseReaderMarkers(sheet),
          ),
        ],
      ),
    ),
  );
  if (selected == null || selected == beigeAppearance.value) return;
  try {
    final store = await SharedPreferences.getInstance();
    if (!await store.setBool(_key, selected)) {
      throw StateError('Appearance write failed');
    }
    beigeAppearance.value = selected;
  } catch (_) {
    if (context.mounted) showSideNotice(context, l.failedAction);
  }
}
