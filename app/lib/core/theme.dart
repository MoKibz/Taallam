import 'package:flutter/material.dart';

abstract final class MadrasaSpace {
  static const double xs = 4,
      sm = 8,
      md = 12,
      lg = 16,
      xl = 24,
      xxl = 32,
      tap = 48;
}

abstract final class MadrasaType {
  static const double small = 13,
      body = 16,
      title = 20,
      heading = 25,
      display = 31;

  /// The app's Latin interface face. Arabic and Urdu fall back to the system.
  static const family = 'Inter';

  /// Equal-width digits for timers and counts that change while on screen.
  static const figures = [FontFeature.tabularFigures()];
}

abstract final class MadrasaRadius {
  static const double small = 8, field = 14, button = 16, card = 22, sheet = 30;
}

abstract final class MadrasaMotion {
  static const press = Duration(milliseconds: 100);
  static const standard = Duration(milliseconds: 250);
  static const sheet = Duration(milliseconds: 300);
  static const screen = Duration(milliseconds: 350);
  static const pageTurn = Duration(milliseconds: 320);
  static const mark = Duration(milliseconds: 280);
  static const incomingPulse = Duration(milliseconds: 1600);
  static const chromeTimeout = Duration(seconds: 3);
  static const standardCurve = Cubic(.2, 0, 0, 1);
  static const enterCurve = Cubic(.05, .7, .1, 1);
  static const exitCurve = Cubic(.3, 0, .8, .15);
}

typedef MadrasaColors = ({
  Color paper,
  Color surface,
  Color surface2,
  Color line,
  Color ink,
  Color ink2,
  Color ink3,
  Color accent,
  Color accentSoft,
  Color onAccent,
  Color second,
  Color secondSoft,
  Color mark,
  Color quranPage,
  Color callBackground,
  Color callForeground,
});

const MadrasaColors manuscript = (
  paper: Color(0xfff5f2ec),
  surface: Color(0xfffcfaf6),
  surface2: Color(0xffece7de),
  line: Color(0xffd9d2c5),
  ink: Color(0xff1c2233),
  ink2: Color(0xff4a5062),
  ink3: Color(0xff666b78),
  accent: Color(0xff2b3a67),
  accentSoft: Color(0xffe3e7f2),
  onAccent: Color(0xfffcfaf6),
  second: Color(0xff9a7b3c),
  secondSoft: Color(0xfff1ebdb),
  mark: Color(0xffa4493a),
  quranPage: Color(0xfffbf8f0),
  callBackground: Color(0xff1b2444),
  callForeground: Color(0xfffcfaf6),
);

const MadrasaColors night = (
  paper: Color(0xff1b1916),
  surface: Color(0xff24211d),
  surface2: Color(0xff2c2924),
  line: Color(0xff3a362f),
  ink: Color(0xffede6d6),
  ink2: Color(0xffb9b1a0),
  ink3: Color(0xff968e7e),
  accent: Color(0xff8fc2a5),
  accentSoft: Color(0xff22332a),
  onAccent: Color(0xff12241b),
  second: Color(0xffd1b170),
  secondSoft: Color(0xff332b1a),
  mark: Color(0xffe08b6e),
  quranPage: Color(0xff1e1c19),
  callBackground: Color(0xff192922),
  callForeground: Color(0xffede6d6),
);

const MadrasaColors taallamBeige = (
  paper: Color(0xfff5e6c8),
  surface: Color(0xfffff7e8),
  surface2: Color(0xffeedcbb),
  line: Color(0xffcdba96),
  ink: Color(0xff35271c),
  ink2: Color(0xff59442d),
  ink3: Color(0xff705b42),
  accent: Color(0xff973f01),
  accentSoft: Color(0xfff2d9b6),
  onAccent: Color(0xfffff8eb),
  second: Color(0xff765b24),
  secondSoft: Color(0xffede1b8),
  mark: Color(0xff983c36),
  quranPage: Color(0xfffff9ed),
  callBackground: Color(0xff38271b),
  callForeground: Color(0xfffff7e8),
);

class _Palette extends ThemeExtension<_Palette> {
  const _Palette(this.colors);
  final MadrasaColors colors;
  @override
  _Palette copyWith({MadrasaColors? colors}) => _Palette(colors ?? this.colors);
  @override
  _Palette lerp(_Palette? other, double t) => t < .5 ? this : other ?? this;
}

extension ManuscriptAppearance on BuildContext {
  MadrasaColors get colors =>
      Theme.of(this).extension<_Palette>()?.colors ??
      (Theme.of(this).brightness == Brightness.dark ? night : manuscript);
}

class _ScreenTransition extends PageTransitionsBuilder {
  const _ScreenTransition();
  @override
  Duration get transitionDuration => MadrasaMotion.screen;
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final opacity = animation.drive(
      CurveTween(curve: MadrasaMotion.standardCurve),
    );
    final reduced = MediaQuery.disableAnimationsOf(context);
    return FadeTransition(
      opacity: opacity,
      child: reduced
          ? child
          : SlideTransition(
              position: animation
                  .drive(CurveTween(curve: MadrasaMotion.enterCurve))
                  .drive(Tween(begin: const Offset(0, .025), end: Offset.zero)),
              child: child,
            ),
    );
  }
}

ThemeData madrasaTheme([
  Brightness brightness = Brightness.light,
  bool beige = false,
]) {
  final c = brightness == Brightness.dark
      ? night
      : beige
      ? taallamBeige
      : manuscript;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: c.accent,
        brightness: brightness,
      ).copyWith(
        primary: c.accent,
        onPrimary: c.onAccent,
        primaryContainer: c.accentSoft,
        onPrimaryContainer: c.ink,
        surface: c.surface,
        onSurface: c.ink,
        surfaceContainerLowest: c.paper,
        surfaceContainerLow: c.paper,
        surfaceContainer: c.surface2,
        surfaceContainerHigh: c.surface2,
        surfaceContainerHighest: c.surface2,
        onSurfaceVariant: c.ink2,
        secondary: c.second,
        secondaryContainer: c.secondSoft,
        outline: c.ink3,
        outlineVariant: c.line,
        error: c.mark,
        surfaceTint: Colors.transparent,
      );
  final base = ThemeData(
    extensions: [_Palette(c)],
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: MadrasaType.family,
  );
  final heading = TextStyle(
    fontWeight: FontWeight.w600,
    color: c.ink,
    height: 1.24,
  );
  final text = base.textTheme
      .apply(bodyColor: c.ink, displayColor: c.ink)
      .copyWith(
        displaySmall: heading.copyWith(
          fontSize: MadrasaType.display + 3,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.15,
          height: 1.1,
        ),
        headlineMedium: heading.copyWith(
          fontSize: MadrasaType.display + 3,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.15,
          height: 1.1,
        ),
        headlineSmall: heading.copyWith(
          fontSize: MadrasaType.heading,
          letterSpacing: -.3,
        ),
        titleLarge: heading.copyWith(fontSize: MadrasaType.title),
        titleMedium: heading.copyWith(fontSize: MadrasaType.body),
        bodyLarge: TextStyle(
          fontSize: MadrasaType.body,
          color: c.ink,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          fontSize: MadrasaType.body,
          color: c.ink,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          fontSize: MadrasaType.small,
          color: c.ink3,
          height: 1.4,
        ),
        labelLarge: TextStyle(
          color: c.ink,
          fontSize: MadrasaType.body,
          fontWeight: FontWeight.w600,
        ),
      )
      .apply(fontFamily: MadrasaType.family);
  const shape = StadiumBorder();
  const target = Size(MadrasaSpace.tap, MadrasaSpace.tap);
  // Fields are soft filled shapes with a hairline, not heavy outlined boxes.
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(MadrasaRadius.field),
    borderSide: BorderSide(color: c.line.withValues(alpha: .55)),
  );
  return base.copyWith(
    visualDensity: VisualDensity.standard,
    splashFactory: NoSplash.splashFactory,
    hoverColor: c.ink.withValues(alpha: .04),
    highlightColor: c.accent.withValues(alpha: .08),
    focusColor: c.accent.withValues(alpha: .12),
    scaffoldBackgroundColor: c.paper,
    canvasColor: c.paper,
    dividerColor: c.line,
    textTheme: text,
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const _ScreenTransition(),
      },
    ),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: c.paper,
      foregroundColor: c.ink,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 52,
      titleTextStyle: text.titleLarge,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: border,
      enabledBorder: border,
      filled: true,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: c.accent, width: 1.5),
      ),
      errorBorder: border.copyWith(borderSide: BorderSide(color: c.mark)),
      focusedErrorBorder: border.copyWith(
        borderSide: BorderSide(color: c.mark, width: 1.5),
      ),
      disabledBorder: border.copyWith(
        borderSide: BorderSide(color: c.line.withValues(alpha: .3)),
      ),
      fillColor: c.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: MadrasaSpace.lg,
        vertical: 14,
      ),
      labelStyle: TextStyle(color: c.ink3, fontSize: MadrasaType.body),
      floatingLabelStyle: TextStyle(color: c.ink2, fontWeight: FontWeight.w600),
      hintStyle: TextStyle(color: c.ink3),
    ),
    // A two-way choice reads as one pill with a sliding highlight, with no
    // dividers or outlines between the options.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(shape),
        side: const WidgetStatePropertyAll(BorderSide.none),
        visualDensity: VisualDensity.standard,
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: MadrasaSpace.lg),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.accent : c.surface2,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.onAccent : c.ink2,
        ),
        textStyle: WidgetStatePropertyAll(
          TextStyle(
            fontFamily: MadrasaType.family,
            fontSize: MadrasaType.small + 1,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: c.line.withValues(alpha: .7)),
      backgroundColor: c.surface,
      selectedColor: c.accent,
      checkmarkColor: c.onAccent,
      showCheckmark: false,
      labelStyle: TextStyle(
        fontFamily: MadrasaType.family,
        fontSize: MadrasaType.small + 1,
        fontWeight: FontWeight.w600,
        color: c.ink2,
      ),
      secondaryLabelStyle: TextStyle(
        fontFamily: MadrasaType.family,
        fontSize: MadrasaType.small + 1,
        fontWeight: FontWeight.w600,
        color: c.onAccent,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.surface,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MadrasaRadius.button),
        side: BorderSide(color: c.line.withValues(alpha: .6)),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(c.surface),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MadrasaRadius.button),
          ),
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? c.accent : c.surface2,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? c.onAccent : c.ink3,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: BorderSide(color: c.ink3, width: 1.5),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.ink,
      contentTextStyle: TextStyle(
        fontFamily: MadrasaType.family,
        color: c.paper,
        fontSize: MadrasaType.body,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MadrasaRadius.button),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: target,
        shape: shape,
        animationDuration: MadrasaMotion.press,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: target,
        shape: shape,
        side: BorderSide(color: c.line),
        animationDuration: MadrasaMotion.press,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: target, shape: shape),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: target),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.ink2,
      selectedColor: c.accent,
      selectedTileColor: c.accentSoft,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MadrasaRadius.card),
        side: BorderSide(color: c.line),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MadrasaRadius.sheet),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      indicatorColor: c.accentSoft,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MadrasaRadius.sheet),
      ),
    ),
  );
}

/// Stable identification colours for pupil-selected pictures in both themes.
const pictureColors = {
  'car': Color(0xff3d6fb6),
  'rocket': Color(0xff7a5aa6),
  'kite': Color(0xffb5546a),
  'boat': Color(0xff2f8c94),
  'ball': Color(0xffc4703c),
  'plane': Color(0xff4e6e8e),
  'bike': Color(0xff8a7a3a),
};
const pictureStroke = Colors.white;

/// Keep the sheet anchored while fading when the device requests reduced motion.
Future<T?> showMadrasaSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool showDragHandle = true,
  bool dismissOnOutsideOrDrag = true,
  bool useSafeArea = true,
}) {
  if (!MediaQuery.disableAnimationsOf(context)) {
    return showModalBottomSheet<T>(
      context: context,
      builder: builder,
      isScrollControlled: isScrollControlled,
      isDismissible: dismissOnOutsideOrDrag,
      enableDrag: dismissOnOutsideOrDrag,
      showDragHandle: showDragHandle,
      useSafeArea: useSafeArea,
      sheetAnimationStyle: const AnimationStyle(
        duration: MadrasaMotion.sheet,
        reverseDuration: MadrasaMotion.standard,
        curve: MadrasaMotion.enterCurve,
        reverseCurve: MadrasaMotion.exitCurve,
      ),
    );
  }
  final captured = InheritedTheme.capture(
    from: context,
    to: Navigator.of(context).context,
  );
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: false,
    barrierDismissible: dismissOnOutsideOrDrag,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    transitionDuration: MadrasaMotion.press,
    pageBuilder: (sheet, _, _) => captured.wrap(
      SafeArea(
        top: useSafeArea,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 640,
              maxHeight:
                  MediaQuery.sizeOf(sheet).height *
                  (isScrollControlled ? 1 : 9 / 16),
            ),
            child: Material(
              color: sheet.colors.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(MadrasaRadius.sheet),
              ),
              clipBehavior: Clip.antiAlias,
              child: Builder(builder: builder),
            ),
          ),
        ),
      ),
    ),
  );
}
