import 'package:flutter/material.dart';

const ink = Color(0xff182d25);
const pine = Color(0xff235940);
const paper = Color(0xfffaf8f1);
ThemeData madrasaTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: pine,
    surface: paper,
  ).copyWith(primary: pine, onSurface: ink);
  return ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: paper,
    dividerTheme: const DividerThemeData(color: Color(0xffd9ded3), space: 1),
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      centerTitle: false,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      filled: true,
      fillColor: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(56, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    ),
  );
}
