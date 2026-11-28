import 'package:flutter/foundation.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'core/app.dart';

void main() {
  // Lets release builds subset every Lucide weight font, not only the one used.
  LucideIcons.forceCompileTimeTreeShaking();
  launchMadrasa(
    family:
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android,
  );
}
