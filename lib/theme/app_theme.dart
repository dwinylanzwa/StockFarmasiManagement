import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tema HalObat mengikuti Figma "FIKS 2".
abstract final class AppTheme {
  static const Color biruMuda = Color(0xFF7DA8FF);
  static const Color biru = Color(0xFF5E7EBF);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    var scheme = ColorScheme.fromSeed(seedColor: biru, brightness: brightness);
    if (brightness == Brightness.light) {
      scheme = scheme.copyWith(
        primary: biru,
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFD7E4FF),
        onPrimaryContainer: const Color(0xFF2C3B59),
        surface: const Color(0xFFF2F6FF),
        onSurface: const Color(0xFF2C3B59),
        onSurfaceVariant: const Color(0xFF4B6599),
        surfaceContainerLowest: Colors.white,
        outlineVariant: const Color(0xFFD7E4FF),
      );
    }

    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    OutlineInputBorder garis(Color warna, [double tebal = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: warna, width: tebal),
        );

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLowest,
        hintStyle: TextStyle(
          color: scheme.primary.withValues(alpha: 0.45),
          fontSize: 12,
        ),
        border: garis(scheme.outlineVariant),
        enabledBorder: garis(scheme.outlineVariant),
        focusedBorder: garis(scheme.primary, 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(46),
          shape: const StadiumBorder(),
        ),
      ),
    );
  }
}