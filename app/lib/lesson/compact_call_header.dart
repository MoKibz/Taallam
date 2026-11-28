import 'package:flutter/material.dart';

/// On a phone, give status and recovery messages the whole reading width.
/// Keep enough space for the printed page even at large accessibility sizes.
class CompactCallHeader extends StatelessWidget {
  const CompactCallHeader({
    super.key,
    required this.panel,
    this.controls = const [],
  });
  final Widget panel;
  final List<Widget> controls;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .4,
    ),
    child: SingleChildScrollView(
      primary: false,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 12, 6),
      child: LayoutBuilder(
        builder: (context, bounds) {
          if (controls.isEmpty) return panel;
          if (bounds.maxWidth >= 500) {
            return Row(
              children: [
                Expanded(child: panel),
                ...controls,
              ],
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              panel,
              Wrap(alignment: WrapAlignment.end, children: controls),
            ],
          );
        },
      ),
    ),
  );
}
