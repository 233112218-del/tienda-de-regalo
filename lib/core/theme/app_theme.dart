import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Paleta "Boutique elegante": azul marino y dorado sobre crema.
class AppColors {
  static const beige = Color(0xFFF6F1E7); // fondo crema liso
  static const paper = Color(0xFFFFFDF8); // tarjetas
  static const line = Color(0xFFE3D9C6); // bordes suaves
  static const navy = Color(0xFF13294B);
  static const blue = Color(0xFF315F9B);
  // Antes era azul claro; ahora es un arena cálido para fondos de imagen y
  // chips, así todas las pantallas que lo usan siguen la nueva paleta.
  static const lightBlue = Color(0xFFE9DCC4);
  static const gold = Color(0xFFD4A44C);
  static const goldInk = Color(0xFF8A5E12); // dorado oscuro legible para precios
  static const ink = Color(0xFF17191D);
}

/// Tipografías: Playfair Display (serif) para títulos, Nunito Sans para texto.
class AppFonts {
  static TextStyle title({
    double size = 20,
    Color color = AppColors.navy,
    FontWeight weight = FontWeight.w700,
  }) => GoogleFonts.playfairDisplay(
    fontSize: size,
    color: color,
    fontWeight: weight,
  );
}

class AppTheme {
  static ThemeData get theme {
    final base = ThemeData(useMaterial3: true);
    final bodyText = GoogleFonts.nunitoSansTextTheme(base.textTheme);
    final textTheme = bodyText.copyWith(
      displayLarge: GoogleFonts.playfairDisplay(textStyle: bodyText.displayLarge),
      displayMedium: GoogleFonts.playfairDisplay(textStyle: bodyText.displayMedium),
      displaySmall: GoogleFonts.playfairDisplay(textStyle: bodyText.displaySmall),
      headlineLarge: GoogleFonts.playfairDisplay(textStyle: bodyText.headlineLarge),
      headlineMedium: GoogleFonts.playfairDisplay(textStyle: bodyText.headlineMedium),
      headlineSmall: GoogleFonts.playfairDisplay(textStyle: bodyText.headlineSmall),
      titleLarge: GoogleFonts.playfairDisplay(
        textStyle: bodyText.titleLarge,
        fontWeight: FontWeight.w700,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.beige,
      textTheme: textTheme,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.navy,
        primary: AppColors.navy,
        secondary: AppColors.gold,
        surface: AppColors.paper,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: GoogleFonts.playfairDisplay(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.paper,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.navy,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: GoogleFonts.nunitoSans(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.line, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.line, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.navy, width: 1.5),
        ),
      ),
    );
  }
}
