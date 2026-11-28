import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color ink = Color(0xFF17212B);
  static const Color ink2 = Color(0xFF202A34);
  static const Color topBarBg = Color(0xFF151E27);
  static const Color orange = Color(0xFFFF6818);
  static const Color orangeLight = Color(0xFFFF7A22);
  static const Color bg = Color(0xFFF5F6F8);
  static const Color cardBg = Colors.white;
  static const Color line = Color(0xFFE7E9ED);
  static const Color muted = Color(0xFF78818C);
  static const Color success = Color(0xFF15803D);
  static const Color successBg = Color(0xFFDCFCE7);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerBg = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFF92400E);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color totalBoxBg = Color(0xFFFFF0D8);
  static const Color whatsappGreen = Color(0xFF25D366);

  static TextTheme getTextThemeForFont(String fontName) {
    switch (fontName.trim().toLowerCase()) {
      case 'poppins':
        return GoogleFonts.poppinsTextTheme();
      case 'roboto':
        return GoogleFonts.robotoTextTheme();
      case 'montserrat':
        return GoogleFonts.montserratTextTheme();
      case 'plus jakarta sans':
      case 'plusjakartasans':
        return GoogleFonts.plusJakartaSansTextTheme();
      case 'lato':
        return GoogleFonts.latoTextTheme();
      case 'open sans':
      case 'opensans':
        return GoogleFonts.openSansTextTheme();
      case 'nunito':
        return GoogleFonts.nunitoTextTheme();
      case 'outfit':
        return GoogleFonts.outfitTextTheme();
      case 'raleway':
        return GoogleFonts.ralewayTextTheme();
      case 'ubuntu':
        return GoogleFonts.ubuntuTextTheme();
      case 'inter':
      default:
        return GoogleFonts.interTextTheme();
    }
  }

  static ThemeData lightTheme({
    Color accentColor = orange,
    String fontFamily = 'Poppins',
  }) {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: bg,
      primaryColor: accentColor,
      colorScheme: ColorScheme.light(
        primary: accentColor,
        secondary: orangeLight,
        surface: cardBg,
        onSurface: ink,
      ),
      textTheme: getTextThemeForFont(fontFamily),
      dividerTheme: const DividerThemeData(
        color: line,
        thickness: 1,
        space: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: BorderSide(color: accentColor, width: 1.5),
        ),
        hintStyle: const TextStyle(color: muted, fontSize: 13),
      ),
    );
  }
}
