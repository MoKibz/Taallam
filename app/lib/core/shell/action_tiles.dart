import 'package:flutter/material.dart';

import '../theme.dart';

class ActionTile {
  const ActionTile({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.count = 0,
    this.key,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  /// The one main action is filled with the accent colour.
  final bool primary;
  final int count;
  final Key? key;
}

/// A row of large square tiles for a screen's main actions, label beneath.
class ActionTiles extends StatelessWidget {
  const ActionTiles({super.key, required this.tiles});
  final List<ActionTile> tiles;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: c.ink,
      fontWeight: FontWeight.w600,
      height: 1.25,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, tile) in tiles.indexed) ...[
          if (i > 0) const SizedBox(width: MadrasaSpace.md),
          Expanded(
            child: Semantics(
              key: tile.key,
              button: true,
              enabled: tile.onPressed != null,
              label: tile.count > 0
                  ? '${tile.label} ${tile.count}'
                  : tile.label,
              onTap: tile.onPressed,
              excludeSemantics: true,
              child: Opacity(
                opacity: tile.onPressed == null ? .45 : 1,
                child: InkWell(
                  borderRadius: BorderRadius.circular(MadrasaRadius.card),
                  onTap: tile.onPressed,
                  child: Column(
                    children: [
                      Container(
                        height: 64,
                        decoration: BoxDecoration(
                          color: tile.primary ? c.accent : c.surface,
                          border: tile.primary
                              ? null
                              : Border.all(color: c.line),
                          borderRadius: BorderRadius.circular(
                            MadrasaRadius.card,
                          ),
                        ),
                        child: Center(
                          child: Badge(
                            isLabelVisible: tile.count > 0,
                            label: Text('${tile.count}'),
                            backgroundColor: c.mark,
                            textColor: c.onAccent,
                            child: Icon(
                              tile.icon,
                              size: 24,
                              color: tile.primary ? c.onAccent : c.ink,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: MadrasaSpace.sm),
                      Text(
                        tile.label,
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
      ],
    );
  }
}
