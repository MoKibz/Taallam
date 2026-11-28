import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'theme.dart';

/// Shows one notice at the trailing edge. Repeated failures stay quiet across
/// retries and route changes, including after the user dismisses the notice.
void showSideNotice(BuildContext context, String message) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  final notices = _byOverlay[overlay] ??= _NoticeSlot();
  notices.show(overlay, message, MediaQuery.accessibleNavigationOf(context));
}

final _byOverlay = Expando<_NoticeSlot>();

class _NoticeSlot {
  OverlayEntry? entry;
  final elapsed = Stopwatch()..start();
  final recent = <String, Duration>{};

  void dismiss() {
    entry?.remove();
    entry?.dispose();
    entry = null;
  }

  void show(OverlayState overlay, String message, bool persistent) {
    final now = elapsed.elapsed;
    recent.removeWhere((_, at) => now - at >= const Duration(seconds: 12));
    if (recent.containsKey(message)) return;
    recent[message] = now;
    dismiss();
    late final OverlayEntry next;
    next = OverlayEntry(
      builder: (context) => PositionedDirectional(
        end: 12,
        top: MediaQuery.paddingOf(context).top + 12,
        child: _SideNotice(
          message: message,
          persistent: persistent,
          onClose: () {
            if (identical(next, entry)) dismiss();
          },
        ),
      ),
    );
    entry = next;
    overlay.insert(next);
  }
}

class _SideNotice extends StatefulWidget {
  const _SideNotice({
    required this.message,
    required this.persistent,
    required this.onClose,
  });
  final bool persistent;
  final String message;
  final VoidCallback onClose;

  @override
  State<_SideNotice> createState() => _SideNoticeState();
}

class _SideNoticeState extends State<_SideNotice> {
  Timer? expiry;
  @override
  void initState() {
    super.initState();
    if (!widget.persistent) {
      expiry = Timer(const Duration(seconds: 6), widget.onClose);
    }
  }

  @override
  void dispose() {
    expiry?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return TweenAnimationBuilder<double>(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : MadrasaMotion.standard,
      tween: Tween(begin: 0, end: 1),
      curve: MadrasaMotion.enterCurve,
      builder: (context, value, child) => Transform.translate(
        offset: Offset((rtl ? -1 : 1) * 28 * (1 - value), 0),
        child: Opacity(opacity: value, child: child),
      ),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Material(
          elevation: 5,
          shadowColor: c.ink.withValues(alpha: .22),
          color: c.surface,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: c.line),
            borderRadius: BorderRadius.circular(20),
          ),
          child: SizedBox(
            width: math.min(
              340.0,
              math.max(0.0, MediaQuery.sizeOf(context).width - 24),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: 14,
                end: 4,
                top: 4,
                bottom: 4,
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.info, size: 19, color: c.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.message,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    onPressed: widget.onClose,
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
