import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../core/theme.dart';
import '../l10n/call_issue_strings.dart';
import 'call_issue.dart';

class CallStatusCard extends StatelessWidget {
  const CallStatusCard({super.key, required this.issue, required this.onRetry});
  final CallIssue issue;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final copy = callIssueText(context, issue);
    final colors = context.colors;
    final theme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface2,
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(MadrasaRadius.button),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        switch (issue) {
                          CallIssue.camera => LucideIcons.videoOff,
                          CallIssue.microphone => LucideIcons.micOff,
                          _ => LucideIcons.phoneOff,
                        },
                        size: 18,
                        color: colors.ink2,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(copy.title, style: theme.titleSmall),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    copy.detail,
                    style: theme.bodyMedium?.copyWith(color: colors.ink2),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton(
                onPressed: onRetry,
                child: Text(copy.action, textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
