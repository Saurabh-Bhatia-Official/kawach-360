import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryNavy = Color(0xFF0F2942);
  static const Color callEmerald = Color(0xFF0F766E);
  static const Color dangerRed = Color(0xFFDC2626);
  static const Color warningAmber = Color(0xFFB45309);
  static const Color surfaceLight = Color(0xFFF4F6F9);
  static const Color borderLight = Color(0xFFE2E8F0);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primaryNavy,
      brightness: Brightness.light,
      primary: primaryNavy,
      secondary: callEmerald,
      error: dangerRed,
      surface: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: surfaceLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: primaryNavy,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: primaryNavy,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: borderLight),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primaryNavy, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          side: const BorderSide(color: borderLight),
        ),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF38BDF8),
      brightness: Brightness.dark,
      secondary: const Color(0xFF2DD4BF),
      error: const Color(0xFFF87171),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0B1220),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF111A2C),
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF111A2C),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFF24324B)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0F172A),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF24324B)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF24324B)),
        ),
      ),
    );
  }

  static Color parseHex(String hex, {Color fallback = primaryNavy}) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length != 6) return fallback;
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    return parsed != null ? Color(parsed) : fallback;
  }

  static IconData categoryIcon(String iconName) {
    switch (iconName) {
      case 'family_restroom':
        return Icons.family_restroom_rounded;
      case 'local_hospital':
        return Icons.local_hospital_rounded;
      case 'shield':
        return Icons.shield_rounded;
      case 'local_fire_department':
        return Icons.local_fire_department_rounded;
      case 'business':
        return Icons.business_rounded;
      case 'home':
        return Icons.home_rounded;
      case 'build':
        return Icons.build_rounded;
      default:
        return Icons.label_rounded;
    }
  }

  static Color statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'COMPLETED':
        return callEmerald;
      case 'HANDED_OFF':
      case 'INITIATED':
        return const Color(0xFF1D4ED8);
      case 'CANCELLED':
        return warningAmber;
      case 'FAILED':
      case 'UNSUPPORTED':
        return dangerRed;
      default:
        return const Color(0xFF475569);
    }
  }

  static String formatMethodLabel(String method) {
    switch (method.toUpperCase()) {
      case 'NATIVE_DIALER':
        return 'Native Dialer';
      case 'TEL_LINK':
        return 'Telephone Link';
      case 'SIP_URI':
        return 'SIP / VoIP';
      case 'VOIP_APP':
        return 'VoIP App';
      case 'MANUAL_COPY':
        return 'Manual Copy';
      default:
        return method;
    }
  }
}
