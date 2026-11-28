import 'package:flutter/material.dart';

import '../theme.dart';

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
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: c.surface2,
                                      borderRadius: BorderRadius.circular(
                                        MadrasaRadius.card,
                                      ),
                                    ),
                                    child: Icon(item.icon, color: c.ink),
                                  ),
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
