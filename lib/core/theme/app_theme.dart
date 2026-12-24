import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/app_config_model.dart';

class BrandColors extends ThemeExtension<BrandColors> {
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color surfaceSubtle;
  final Color borderSubtle;

  const BrandColors({
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.surfaceSubtle,
    required this.borderSubtle,
  });

  LinearGradient get heroGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          primary,
          Color.lerp(primary, accent, 0.35) ?? primary,
        ],
      );

  @override
  BrandColors copyWith({
    Color? primary,
    Color? secondary,
    Color? accent,
    Color? surfaceSubtle,
    Color? borderSubtle,
  }) {
    return BrandColors(
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      accent: accent ?? this.accent,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      borderSubtle: borderSubtle ?? this.borderSubtle,
    );
  }

  @override
  BrandColors lerp(ThemeExtension<BrandColors>? other, double t) {
    if (other is! BrandColors) return this;
    return BrandColors(
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      secondary: Color.lerp(secondary, other.secondary, t) ?? secondary,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      surfaceSubtle:
          Color.lerp(surfaceSubtle, other.surfaceSubtle, t) ?? surfaceSubtle,
      borderSubtle:
          Color.lerp(borderSubtle, other.borderSubtle, t) ?? borderSubtle,
    );
  }
}

class AppTheme {
  AppTheme._();

  static Color parseHexColor(String? hex, Color fallback) {
    if (hex == null || hex.trim().isEmpty) return fallback;
    try {
      var cleaned = hex.trim().replaceAll('#', '');
      if (cleaned.length == 6) cleaned = 'FF$cleaned';
      if (cleaned.length != 8) return fallback;
      return Color(int.parse(cleaned, radix: 16));
    } catch (_) {
      return fallback;
    }
  }

  static BrandColors of(BuildContext context) {
    return Theme.of(context).extension<BrandColors>() ??
        BrandColors(
          primary: Theme.of(context).colorScheme.primary,
          secondary: Theme.of(context).colorScheme.secondary,
          accent: Theme.of(context).colorScheme.tertiary,
          surfaceSubtle: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderSubtle: Theme.of(context).dividerColor,
        );
  }

  static ThemeData buildLight(BrandingConfig? branding) {
    final colors = branding?.lightColors;
    final primary = parseHexColor(colors?.primary, const Color(0xFF2563EB));
    final secondary = parseHexColor(colors?.secondary, const Color(0xFF0F172A));
    final accent = parseHexColor(colors?.accent, const Color(0xFF10B981));

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.light,
      primary: primary,
      secondary: secondary,
      tertiary: accent,
      surface: const Color(0xFFF6F8FC),
    );

    const borderColor = Color(0xFFE2E8F0);
    final baseLight = ThemeData.light(useMaterial3: true);
    final textTheme = GoogleFonts.almaraiTextTheme(baseLight.textTheme);
    final fontFamily = GoogleFonts.almarai().fontFamily;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF6F8FC),
      fontFamily: fontFamily,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      extensions: [
        BrandColors(
          primary: primary,
          secondary: secondary,
          accent: accent,
          surfaceSubtle: const Color(0xFFEEF2F7),
          borderSubtle: borderColor,
        ),
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFFF6F8FC),
        foregroundColor: secondary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: GoogleFonts.almarai(
          color: secondary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: borderColor,
        thickness: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: primary.withValues(alpha: 0.14),
        side: const BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
        labelStyle: GoogleFonts.almarai(
          color: secondary,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: GoogleFonts.almarai(
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: GoogleFonts.almarai(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: const BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: GoogleFonts.almarai(fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  static ThemeData buildDark(BrandingConfig? branding) {
    final colors = branding?.darkColors;
    final primary = parseHexColor(colors?.primary, const Color(0xFF60A5FA));
    final secondary = parseHexColor(colors?.secondary, const Color(0xFFF8FAFC));
    final accent = parseHexColor(colors?.accent, const Color(0xFF34D399));

    final onActionColor = primary.computeLuminance() > 0.45
        ? const Color(0xFF090E1A)
        : Colors.white;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
      primary: primary,
      onPrimary: onActionColor,
      secondary: secondary,
      tertiary: accent,
      surface: const Color(0xFF0B1120),
    );

    const cardBg = Color(0xFF131C31);
    const borderColor = Color(0xFF24324D);
    final actionColor = primary.computeLuminance() < 0.08
        ? const Color(0xFF1E293B)
        : primary;
    final baseDark = ThemeData.dark(useMaterial3: true);
    final textTheme = GoogleFonts.almaraiTextTheme(baseDark.textTheme);
    final fontFamily = GoogleFonts.almarai().fontFamily;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFF090E1A),
      fontFamily: fontFamily,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      extensions: [
        BrandColors(
          primary: primary,
          secondary: secondary,
          accent: accent,
          surfaceSubtle: const Color(0xFF1A2540),
          borderSubtle: borderColor,
        ),
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF090E1A),
        foregroundColor: secondary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: GoogleFonts.almarai(
          color: secondary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: borderColor,
        thickness: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardBg,
        selectedColor: primary.withValues(alpha: 0.22),
        side: const BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
        labelStyle: GoogleFonts.almarai(
          color: secondary,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: actionColor,
          foregroundColor: onActionColor,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: GoogleFonts.almarai(
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: secondary,
          textStyle: GoogleFonts.almarai(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: secondary,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: const BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: GoogleFonts.almarai(fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: actionColor,
        foregroundColor: onActionColor,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
