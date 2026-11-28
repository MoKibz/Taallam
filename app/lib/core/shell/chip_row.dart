import 'package:flutter/material.dart';

import '../theme.dart';
import 'motion.dart';

class ChipItem<T> {
  const ChipItem(this.value, this.label, {this.count = 0});
  final T value;
  final String label;

  /// Shown after the label when above zero, such as drafts waiting.
  final int count;
}

/// Horizontally scrolling pills for a screen's views or filters.
class ChipRow<T> extends StatelessWidget {
  const ChipRow({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: MadrasaSpace.lg),
  });
  final List<ChipItem<T>> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final duration = shellMotion(context);
    final text = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(fontSize: MadrasaType.small + 1);
    return SizedBox(
      height: MadrasaSpace.tap,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: MadrasaSpace.sm),
        itemBuilder: (context, i) {
          final item = items[i];
          final active = item.value == selected;
          final label = item.count > 0
              ? '${item.label} ${item.count}'
              : item.label;
          return Semantics(
            key: ValueKey(('chip', item.value)),
            button: true,
            selected: active,
            label: label,
            onTap: () => onSelected(item.value),
            excludeSemantics: true,
            child: InkWell(
              customBorder: shellCapsule,
              onTap: () => onSelected(item.value),
              child: Center(
                child: AnimatedContainer(
                  duration: duration,
                  curve: MadrasaMotion.standardCurve,
                  height: 38,
                  padding: const EdgeInsets.symmetric(
                    horizontal: MadrasaSpace.lg,
                  ),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: active ? c.accent : c.surface2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(active ? 22 : 13),
                    ),
                  ),
                  child: AnimatedDefaultTextStyle(
                    duration: duration,
                    style: text!.copyWith(color: active ? c.onAccent : c.ink),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(item.label),
                        if (item.count > 0) ...[
                          const SizedBox(width: MadrasaSpace.sm - 2),
                          Text(
                            '${item.count}',
                            style: const TextStyle(
                              fontFeatures: MadrasaType.figures,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
