import 'package:flutter/material.dart';

const black = Color(0xFF0B0B0C);
const grey = Color(0xFF8A8D93);
const red = Color(0xFFC8102E);
const white = Color(0xFFFFFFFF);

final appTheme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: black,
  colorScheme: const ColorScheme.dark(
    primary: red,
    onPrimary: white,
    surface: black,
    onSurface: white,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: white),
  ),
);