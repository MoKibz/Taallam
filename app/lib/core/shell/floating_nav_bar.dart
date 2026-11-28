import 'package:flutter/material.dart';

import '../theme.dart';
import 'motion.dart';

class NavItem {
  const NavItem({required this.icon, required this.label, this.count = 0});
  final IconData icon;
  final String label;

  /// A small number on the icon, such as drafts waiting for review.
  final int count;
}

/// Phone navigation as a capsule floating above the safe area. The selected
/// item sits in a pill that slides when the selection moves.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });
  final List<NavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const double height = 64, gap = MadrasaSpace.md;

  /// Space from the bottom edge to the top of the capsule.
  static double clearance(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom + height + gap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final duration = shellMotion(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final label = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontSize: 12, height: 1.2);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        MadrasaSpace.lg,
        0,
        MadrasaSpace.lg,
        gap + bottom,
      ),
      child: Container(
        height: height,
        padding: const EdgeInsets.all(6),
        decoration: ShapeDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              c.surface,
              Color.alphaBlend(c.accentSoft.withValues(alpha: .35), c.surface),
            ],
          ),
          shape: StadiumBorder(side: BorderSide(color: c.line, width: .8)),
          shadows: [
            BoxShadow(
              color: c.ink.withValues(alpha: .10),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth / items.length;
            return Stack(
              children: [
                AnimatedPositionedDirectional(
                  duration: duration,
                  curve: MadrasaMotion.standardCurve,
                  start: width * selectedIndex,
                  top: 0,
                  bottom: 0,
                  width: width,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: c.accent,
                      shape: shellCapsule,
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final (i, item) in items.indexed)
                      Expanded(
                        child: _Item(
                          item: item,
                          active: i == selectedIndex,
                          duration: duration,
                          style: label!,
                          onTap: () => onSelected(i),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.item,
    required this.active,
    required this.duration,
    required this.style,
    required this.onTap,
  });
  final NavItem item;
  final bool active;
  final Duration duration;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final colour = active ? c.onAccent : c.ink2;
    return Semantics(
      container: true,
      button: true,
      selected: active,
      label: item.count > 0 ? '${item.label} ${item.count}' : item.label,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        child: InkWell(
          customBorder: shellCapsule,
          onTap: onTap,
          child: TweenAnimationBuilder<Color?>(
            duration: duration,
            curve: MadrasaMotion.standardCurve,
            tween: ColorTween(end: colour),
            builder: (context, tint, _) => Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Badge(
                  isLabelVisible: item.count > 0,
                  label: Text('${item.count}'),
                  backgroundColor: c.mark,
                  textColor: c.onAccent,
                  offset: const Offset(8, -6),
                  child: AnimatedScale(
                    scale: active ? 1.08 : 1.0,
                    duration: duration,
                    curve: MadrasaMotion.standardCurve,
                    child: Icon(item.icon, size: 21, color: tint),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style.copyWith(color: tint),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
