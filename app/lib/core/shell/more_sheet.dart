import 'package:flutter/material.dart';

import '../theme.dart';
import 'motion.dart';

class MoreItem<T> {
  const MoreItem(this.value, this.icon, this.label);
  final T value;
  final IconData icon;
  final String label;
}

/// Opens a grid of the role's secondary actions and returns the chosen value.
Future<T?> showMoreSheet<T>(
  BuildContext context, {
  required List<MoreItem<T>> items,
  Widget? header,
}) => showMadrasaSheet<T>(
  context: context,
  isScrollControlled: true,
  builder: (sheet) => MoreSheet<T>(
    items: items,
    header: header,
    onSelected: (value) => Navigator.pop(sheet, value),
  ),
);

class MoreSheet<T> extends StatelessWidget {
  const MoreSheet({
    super.key,
    required this.items,
    required this.onSelected,
    this.header,
  });
  final List<MoreItem<T>> items;
  final ValueChanged<T> onSelected;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: c.ink,
      fontWeight: FontWeight.w500,
      height: 1.25,
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          MadrasaSpace.lg,
          0,
          MadrasaSpace.lg,
          MadrasaSpace.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (header != null) ...[
              header!,
              const SizedBox(height: MadrasaSpace.lg),
            ],
            LayoutBuilder(
              builder: (context, box) {
                final columns = box.maxWidth >= 520 ? 5 : 4;
                final width =
                    (box.maxWidth - (columns - 1) * MadrasaSpace.sm) / columns;
                return Wrap(
                  spacing: MadrasaSpace.sm,
                  runSpacing: MadrasaSpace.lg,
                  children: [
                    for (final item in items)
                      SizedBox(
                        width: width,
                        child: Semantics(
                          button: true,
                          label: item.label,
                          onTap: () => onSelected(item.value),
                          excludeSemantics: true,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              MadrasaRadius.card,
                            ),
                            onTap: () => onSelected(item.value),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: MadrasaSpace.xs,
                              ),
                              child: Column(
                                children: [
                                  _ToolIcon(icon: item.icon),
                                  const SizedBox(height: MadrasaSpace.sm),
                                  Text(
                                    item.label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: label,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolIcon extends StatefulWidget {
  const _ToolIcon({required this.icon});
  final IconData icon;
  @override
  State<_ToolIcon> createState() => _ToolIconState();
}

class _ToolIconState extends State<_ToolIcon> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MouseRegion(
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: AnimatedScale(
        scale: hovered ? 1.06 : 1,
        duration: shellMotion(context, MadrasaMotion.press),
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                c.surface,
                Color.alphaBlend(c.accent.withValues(alpha: .10), c.surface2),
              ],
            ),
            border: Border.all(color: c.line, width: .8),
            borderRadius: BorderRadius.circular(17),
            boxShadow: [
              BoxShadow(
                color: c.ink.withValues(alpha: .06),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(widget.icon, size: 23, color: c.accent),
        ),
      ),
    );
  }
}
