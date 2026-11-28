import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';

/// A pupil or parent can leave a live lesson without ending it for others.
Future<bool> confirmLessonExit(BuildContext context) async {
  final l = AppLocalizations.of(context)!;
  bool finalStep = false;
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
                finalStep ? l.callLeaveNow : l.callLeaveQuestion,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(l.callLeaveDetail),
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
                child: Text(finalStep ? l.lessonLeave : l.callContinue),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return result == true;
}
