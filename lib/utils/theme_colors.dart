import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math';

// Color palette
const Color kPrimaryColor = Color(0xFF0ABAB5); // Main teal
const Color kAccentColor = Color(0xFF56DFCF); // Bright turquoise
const Color kBackgroundColor = Color(0xFFADEED9); // Mint background
const Color kSurfaceColor = Color(0xFFFFEDF3); // Light pink surface

final ThemeData customTheme = ThemeData(
  colorScheme: ColorScheme(
    brightness: Brightness.light,
    primary: kPrimaryColor,
    onPrimary: Colors.white,
    secondary: kAccentColor,
    onSecondary: Colors.black,
    background: kSurfaceColor,
    onBackground: Colors.black87,
    surface: kBackgroundColor,
    onSurface: Colors.black87,
    error: Colors.red,
    onError: Colors.white,
  ),
  scaffoldBackgroundColor: kSurfaceColor,
  appBarTheme: AppBarTheme(
    backgroundColor: kPrimaryColor,
    foregroundColor: Colors.white,
    elevation: 0,
  ),
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: kPrimaryColor,
    foregroundColor: Colors.white,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: kPrimaryColor,
      foregroundColor: Colors.white,
      textStyle: GoogleFonts.rokkitt(fontWeight: FontWeight.bold),
    ),
  ),
  textTheme: GoogleFonts.rokkittTextTheme().copyWith(
    bodyMedium: GoogleFonts.rokkitt(color: Colors.black87),
    titleLarge: GoogleFonts.rokkitt(
      color: Colors.black,
      fontWeight: FontWeight.bold,
    ),
  ),
);

Color getRandomColor(String groupId) {
  final hash = groupId.hashCode;
  final r = (hash & 0xFF0000) >> 16;
  final g = (hash & 0x00FF00) >> 8;
  final b = (hash & 0x0000FF);

  return Color.fromARGB(255, r, g, b).withOpacity(0.8);
}
