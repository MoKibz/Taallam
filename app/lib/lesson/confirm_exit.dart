import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';

/// Family members confirm twice. The teacher's completed wrap-up is the first
/// confirmation, so only the final "end for everyone" step is shown there.
Future<bool> confirmLessonExit(
  BuildContext context, {
  bool endForAll = false,
}) async {
  final l = AppLocalizations.of(context)!;
  bool finalStep = endForAll;
  final result = await showMadrasaSheet<bool>(
    context: context,
    builder: (sheet) => StatefulBuilder(
      builder: (context, setStep) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                endForAll
                    ? l.callEndEveryone
                    : finalStep
                    ? l.callLeaveNow
                    : l.callLeaveQuestion,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(endForAll ? l.callEndDetail : l.callLeaveDetail),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(sheet, false),
                child: Text(l.callStay),
              ),
              TextButton(
                key: ValueKey(
                  finalStep ? 'call-confirm-exit' : 'call-continue-exit',
                ),
                onPressed: () {
                  if (finalStep) {
                    Navigator.pop(sheet, true);
                  } else {
                    setStep(() => finalStep = true);
                  }
                },
                child: Text(
                  endForAll
                      ? l.lessonFinish
                      : finalStep
                      ? l.lessonLeave
                      : l.callContinue,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return result == true;
}
