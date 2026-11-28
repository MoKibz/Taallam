import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../profile/profile_labels.dart';
import 'update_templates.dart';

class SentUpdate extends StatefulWidget {
  const SentUpdate({super.key, required this.message});
  final ParentMessage message;
  @override
  State<SentUpdate> createState() => _SentUpdateState();
}

class _SentUpdateState extends State<SentUpdate> {
  FlutterTts? voice;
  bool simple = false, speaking = false, unavailable = false;
  int playback = 0;
  String get body => simple
      ? widget.message.bodySimple ?? widget.message.body
      : widget.message.body;

  void stop() {
    playback++;
    speaking = false;
    final current = voice;
    if (current != null) {
      unawaited(current.stop().then<void>((_) {}, onError: (_) {}));
    }
  }

  Future<void> speak() async {
    if (speaking) {
      setState(stop);
      return;
    }
    final id = ++playback;
    setState(() {
      speaking = true;
      unavailable = false;
    });
    try {
      final engine = voice ??= FlutterTts();
      final languages = (await engine.getLanguages as List).whereType<String>();
      final desired = widget.message.language
          .toLowerCase()
          .split(RegExp('[-_]'))
          .first;
      final tag = languages
          .where((s) => s.toLowerCase().split(RegExp('[-_]')).first == desired)
          .firstOrNull;
      if (tag == null) throw StateError('Voice unavailable');
      if (playback != id) return;
      await engine.setLanguage(tag);
      await engine.awaitSpeakCompletion(true);
      if (playback != id) return;
      final result = await engine.speak(body);
      if (result == 0) throw StateError('Speech failed');
    } catch (_) {
      if (mounted && playback == id) setState(() => unavailable = true);
    } finally {
      if (mounted && playback == id) setState(() => speaking = false);
    }
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final message = widget.message;
    if (message.status != MessageStatus.sent) return const SizedBox.shrink();
    final stamp = message.sentAt?.toLocal();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stamp != null)
          Text(
            localDay(context, stamp),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (message.bodySimple?.trim().isNotEmpty == true &&
            message.bodySimple?.trim() != message.body.trim())
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: MadrasaSpace.sm),
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  minimumSize: const Size(64, MadrasaSpace.tap),
                ),
                segments: [
                  ButtonSegment(value: false, label: Text(l.homeFull)),
                  ButtonSegment(value: true, label: Text(l.homeSimple)),
                ],
                selected: {simple},
                onSelectionChanged: (v) => setState(() {
                  stop();
                  simple = v.single;
                  unavailable = false;
                }),
              ),
            ),
          ),
        Directionality(
          textDirection: messageDirection(message.language),
          child: simple
              ? _SimpleBody(text: body, language: message.language)
              : Text(body, style: Theme.of(context).textTheme.bodyLarge),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: speak,
            icon: Icon(speaking ? LucideIcons.circleStop : LucideIcons.volume2),
            label: Text(speaking ? l.familyStop : l.homeListen),
          ),
        ),
        if (unavailable) Text(l.familyVoiceUnavailable),
      ],
    );
  }
}

class _SimpleBody extends StatelessWidget {
  const _SimpleBody({required this.text, required this.language});
  final String text, language;

  @override
  Widget build(BuildContext context) {
    final l = lookupAppLocalizations(
      Locale({'ur', 'ar'}.contains(language) ? language : 'en'),
    );
    IconData? icon(String line) {
      if ([l.familyPresent, l.familyAbsent, l.familyLate].contains(line)) {
        return LucideIcons.calendarCheck;
      }
      if (line.startsWith(l.familySimpleMarks(0).split('0').first)) {
        return LucideIcons.notebookPen;
      }
      // Limit icons to recognised wording. A teacher can write any message.
      final prompt = l.familySimpleTask('◇').split('◇').first;
      if (prompt.isNotEmpty && line.startsWith(prompt)) {
        return LucideIcons.bookOpen;
      }
      return null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in text.split('\n'))
          Padding(
            padding: const EdgeInsets.only(bottom: MadrasaSpace.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (icon(line) case final IconData symbol) ...[
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.colors.accentSoft,
                      borderRadius: BorderRadius.circular(MadrasaRadius.button),
                    ),
                    child: Icon(symbol, color: context.colors.accent),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    line,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
