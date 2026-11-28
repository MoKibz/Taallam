import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme.dart';
import 'motion.dart';

/// One icon button inside the header capsule.
class HeaderAction {
  const HeaderAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.key,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Key? key;
}

/// Large title with the user's avatar at the start (or a back arrow on a
/// pushed screen) and at most three icon buttons grouped in one capsule.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.caption,
    this.avatar,
    this.avatarTooltip,
    this.onAvatar,
    this.back = false,
    this.actions = const [],
    this.titleChoices = const [],
    this.titleChoicesTooltip,
    this.onTitleChoice,
    this.padding = const EdgeInsetsDirectional.fromSTEB(
      MadrasaSpace.lg,
      MadrasaSpace.md,
      MadrasaSpace.lg,
      MadrasaSpace.sm,
    ),
  }) : assert(actions.length <= 3);

  final String title;

  /// A short muted line under the title, such as today's date.
  final String? caption;
  final Widget? avatar;
  final String? avatarTooltip;
  final VoidCallback? onAvatar;

  /// Pushed detail screens show a back arrow in place of the avatar.
  final bool back;
  final List<HeaderAction> actions;

  /// When set, the title opens a menu to switch between these (id, label).
  final List<(String, String)> titleChoices;
  final String? titleChoicesTooltip;
  final ValueChanged<String>? onTitleChoice;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final theme = Theme.of(context);
    final style = theme.textTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -1.1,
    );
    Widget heading = Text(
      title,
      maxLines: back ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    if (titleChoices.length > 1) {
      heading = PopupMenuButton<String>(
        tooltip: titleChoicesTooltip,
        onSelected: onTitleChoice,
        itemBuilder: (_) => [
          for (final (id, label) in titleChoices)
            PopupMenuItem(value: id, child: Text(label)),
        ],
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: MadrasaSpace.tap),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: heading),
              const SizedBox(width: MadrasaSpace.xs),
              Icon(LucideIcons.chevronDown, color: c.ink2, size: 22),
            ],
          ),
        ),
      );
    }
    final leading = back
        ? IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.maybePop(context),
            style: IconButton.styleFrom(
              backgroundColor: c.surface2,
              foregroundColor: c.ink,
            ),
            icon: const Icon(LucideIcons.arrowLeftDir),
          )
        : avatar == null
        ? null
        : _Avatar(avatar: avatar!, tooltip: avatarTooltip, onTap: onAvatar);
    return Padding(
      padding: padding,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            if (leading != null) ...[
              leading,
              const SizedBox(width: MadrasaSpace.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(header: true, child: heading),
                  if (caption != null)
                    Text(
                      caption!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: c.ink2),
                    ),
                ],
              ),
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(width: MadrasaSpace.md),
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: c.surface2,
                  shape: const StadiumBorder(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: MadrasaSpace.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final a in actions)
                        IconButton(
                          key: a.key,
                          tooltip: a.tooltip,
                          onPressed: a.onPressed,
                          color: c.accent,
                          iconSize: 20,
                          style: IconButton.styleFrom(shape: shellCapsule),
                          icon: Icon(a.icon),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.avatar, this.tooltip, this.onTap});
  final Widget avatar;
  final String? tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final target = Semantics(
      button: onTap != null,
      label: tooltip,
      child: InkResponse(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox.square(
          dimension: MadrasaSpace.tap,
          child: Center(child: avatar),
        ),
      ),
    );
    if (tooltip == null) return target;
    return Tooltip(
      message: tooltip!,
      excludeFromSemantics: true,
      child: target,
    );
  }
}
