import 'package:flutter/widgets.dart';

import '../theme.dart';

/// A theme duration, or none when the device asks for reduced motion.
Duration shellMotion(BuildContext context, [Duration? value]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : value ?? MadrasaMotion.standard;

/// Fully rounded ends for capsules, pills and chips.
const shellCapsule = StadiumBorder();
