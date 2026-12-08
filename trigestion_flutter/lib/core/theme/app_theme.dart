import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Paleta principal (alineada con Laravel TRIGESTION: Sky + Indigo + Slate)
  static const Color primaryColor = Color(0xFF0EA5E9); // Sky 500
  static const Color primaryDarkColor = Color(0xFF0284C7); // Sky 600
  static const Color indigoColor = Color(0xFF4F46E5); // Indigo 600
  static const Color secondaryColor = Color(0xFF10B981); // Emerald 500
  static const Color accentColor = Color(0xFFF59E0B); // Amber 500
  static const Color errorColor = Color(0xFFEF4444); // Rose/Red 500
  static const Color backgroundColor = Color(0xFFF8FAFC); // Slate 50
  static const Color surfaceColor = Colors.white;
  static const Color darkSlateColor = Color(0xFF090E17);
  static const Color textPrimaryColor = Color(0xFF1E293B); // Slate 800
  static const Color textSecondaryColor = Color(0xFF64748B); // Slate 500
  static const Color borderColor = Color(0xFFE2E8F0); // Slate 200

  // Estados
  static const Color successColor = Color(0xFF10B981);
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color infoColor = Color(0xFF0EA5E9);
  static const Color dangerColor = Color(0xFFEF4444);

  // Estados de Venta
  static const Color estadoPendienteColor = Color(0xFFF59E0B);
  static const Color estadoEnProcesoColor = Color(0xFF0EA5E9);
  static const Color estadoEntregadoColor = Color(0xFF10B981);
  static const Color estadoCanceladoColor = Color(0xFFEF4444);

  // Gradientes característicos de TRIGESTION
  static const LinearGradient waterGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0EA5E9), Color(0xFF0284C7), Color(0xFF4F46E5)],
  );

  static const LinearGradient adminGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF090E17), Color(0xFF0F172A), Color(0xFF1E1B4B)],
  );

  static const LinearGradient workerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0284C7), Color(0xFF0369A1), Color(0xFF0F766E)],
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.light,
        primary: primaryColor,
        secondary: indigoColor,
        error: errorColor,
        surface: surfaceColor,
      ),
      textTheme: GoogleFonts.interTextTheme(
        const TextTheme(
          displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: textPrimaryColor),
          displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: textPrimaryColor),
          displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: textPrimaryColor),
          headlineLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: textPrimaryColor),
          headlineMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: textPrimaryColor),
          headlineSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: textPrimaryColor),
          titleLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: textPrimaryColor),
          titleMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimaryColor),
          titleSmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textPrimaryColor),
          bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.normal, color: textPrimaryColor),
          bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.normal, color: textPrimaryColor),
          bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: textSecondaryColor),
          labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimaryColor),
          labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textPrimaryColor),
          labelSmall: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: textSecondaryColor),
        ),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        backgroundColor: surfaceColor,
        foregroundColor: textPrimaryColor,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: textPrimaryColor,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryDarkColor,
          side: const BorderSide(color: borderColor),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: borderColor, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: errorColor),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: errorColor, width: 2),
        ),
      ),
      scaffoldBackgroundColor: backgroundColor,
      dividerColor: borderColor,
    );
  }

  static Color getEstadoVentaColor(String estado) {
    switch (estado.toLowerCase()) {
      case 'pendiente':
        return estadoPendienteColor;
      case 'en proceso':
      case 'en camino':
        return estadoEnProcesoColor;
      case 'entregado':
      case 'finalizado':
      case 'aprobada':
        return estadoEntregadoColor;
      case 'cancelado':
      case 'rechazada':
        return estadoCanceladoColor;
      default:
        return textSecondaryColor;
    }
  }
}
