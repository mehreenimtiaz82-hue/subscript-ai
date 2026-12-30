import 'package:flutter/material.dart';

const black = Color(0xFF0B0B0C);
const grey = Color(0xFF8A8D93);
const red = Color(0xFFC8102E);
const white = Color(0xFFFFFFFF);
final surface = Color.alphaBlend(white.withValues(alpha: 0.05), black);
final line = grey.withValues(alpha: 0.28);

OutlineInputBorder _border(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c));
final _round =
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

final appTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: black,
  colorScheme: ColorScheme.dark(
    primary: red,
    onPrimary: white,
    secondary: red,
    onSecondary: white,
    secondaryContainer: red,
    onSecondaryContainer: white,
    surface: black,
    onSurface: white,
    onSurfaceVariant: grey,
    outline: line,
  ),
  appBarTheme: const AppBarTheme(
      backgroundColor: black, surfaceTintColor: black, centerTitle: false),
  cardTheme: CardThemeData(
    color: surface,
    elevation: 0,
    margin: const EdgeInsets.symmetric(vertical: 6),
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: line)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: surface,
    border: _border(line),
    enabledBorder: _border(line),
    focusedBorder: _border(red),
  ),
  navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface, indicatorColor: red),
  filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          shape: _round,
          textStyle:
              const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
  outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: _round,
          foregroundColor: white,
          side: const BorderSide(color: red))),
  textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: white)),
);
