import 'package:flutter/material.dart';
import '../models/models.dart';
export '../models/models.dart' show MushafLayout;

enum WordHighlight { start, end, mistake, repeated }

class QuranPage extends StatelessWidget {
  const QuranPage({
    super.key,
    required this.page,
    required this.layout,
    this.highlights = const {},
    this.hidden = false,
    this.onWordTap,
    this.onWordLongPress,
  });
  final int page;
  final MushafLayout layout;
  final Map<String, WordHighlight> highlights;
  final bool hidden;
  final ValueChanged<String>? onWordTap, onWordLongPress;
  @override
  Widget build(BuildContext context) {
    if (hidden) return const SizedBox.shrink();
    final ids = page == 1
        ? ['1:1:1', '1:1:2', '1:1:3', '1:1:4']
        : highlights.keys.toList();
    return Wrap(
      textDirection: TextDirection.rtl,
      children: [
        for (final id in ids)
          OutlinedButton(
            onPressed: () => onWordTap?.call(id),
            onLongPress: () => onWordLongPress?.call(id),
            child: Text(id),
          ),
      ],
    );
  }
}
