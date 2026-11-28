import 'package:flutter/foundation.dart';
import 'core/app.dart';

void main() => launchMadrasa(
  family:
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android,
);
