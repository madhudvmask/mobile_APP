import 'package:material_ui/material_ui.dart';

/// Civic Slate-Blue / Royal Indigo palette crafted for Arkavathi Layout 7th Block (BDA, Jakkur).
class AppColors {
  static const Color forestHeader = Color(0xFF173054); // Deep Civic Indigo
  static const Color forest = Color(0xFF1E4273); // Royal BDA Slate-Blue
  static const Color forestDark = Color(0xFF10233F); // Midnight Navy
  static const Color forestSoft = Color(0xFF3A6EA5); // Calm Sky Slate
  static const Color chipBg = Color(0xFFEAF1FA); // Ice Mist Chip
  static const Color sageLight = Color(0xFFD4E4F7); // Soft Sky Tint
  static const Color accentGold = Color(0xFFC98A2E); // Warm Civic Amber
  static const Color surfaceBg = Color(0xFFF6F8FC); // Airy Mist White
  static const Color cardBg = Colors.white;
  static const Color border = Color(0xFFE1E8F2);
  static const Color ink = Color(0xFF142033);
  static const Color muted = Color(0xFF5D6C82);
  static const Color dueBg = Color(0xFFFFF4E3);
  static const Color dueText = Color(0xFFB46200);
  static const Color paidBg = Color(0xFFE4F5F0);
  static const Color paidText = Color(0xFF0E6B58);
  static const Color danger = Color(0xFFC62828);
}

class AppTypography {
  static const String displayFamily = 'Outfit';
  static const String uiFamily = 'DMSans';

  /// Keeps weights light, airy, and refined across all screens (max SemiBold w600).
  static FontWeight _refineLightWeight(FontWeight w, {bool isDisplay = false}) {
    switch (w) {
      case FontWeight.w900:
      case FontWeight.w800:
        return FontWeight.w600;
      case FontWeight.w700:
        return isDisplay ? FontWeight.w500 : FontWeight.w500;
      case FontWeight.w600:
        return FontWeight.w500;
      case FontWeight.w500:
        return FontWeight.w400;
      case FontWeight.w400:
        return FontWeight.w300;
      default:
        return FontWeight.w300;
    }
  }

  /// Light geometric display font (`Outfit`) bundled offline in assets/fonts.
  static TextStyle displayTitle({
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w500,
    Color color = AppColors.forest,
    double letterSpacing = -0.35,
    double? height,
  }) {
    return TextStyle(
      fontFamily: displayFamily,
      fontSize: fontSize,
      fontWeight: _refineLightWeight(fontWeight, isDisplay: true),
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }

  /// Alias retained for compatibility — renders in light geometric `Outfit`.
  static TextStyle serifTitle({
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w500,
    Color color = AppColors.forest,
    double letterSpacing = -0.35,
  }) => displayTitle(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
  );

  /// Light, crisp UI font (`DM Sans`) bundled offline in assets/fonts.
  static TextStyle uiText({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color color = AppColors.ink,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: uiFamily,
      fontSize: fontSize,
      fontWeight: _refineLightWeight(fontWeight),
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }
}

class AppDecorations {
  static BoxDecoration softCard({
    Color color = AppColors.cardBg,
    Color borderColor = AppColors.border,
    double borderWidth = 1,
    double radius = 18,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: borderWidth),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A173054),
          blurRadius: 16,
          offset: Offset(0, 4),
        ),
      ],
    );
  }
}

class AppTheme {
  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.forest,
      primary: AppColors.forest,
      secondary: AppColors.accentGold,
      surface: AppColors.surfaceBg,
      error: AppColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.uiFamily,
      colorScheme: colorScheme,
      textTheme: ThemeData.light().textTheme.apply(
        fontFamily: AppTypography.uiFamily,
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      scaffoldBackgroundColor: AppColors.surfaceBg,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.forestHeader,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.displayTitle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.25,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.forest, width: 1.4),
        ),
        prefixIconColor: AppColors.forest,
        suffixIconColor: AppColors.muted,
        labelStyle: AppTypography.uiText(color: AppColors.muted),
        hintStyle: AppTypography.uiText(color: const Color(0xFF93A3B8), fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          textStyle: AppTypography.uiText(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.forest,
          side: const BorderSide(color: AppColors.forest),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          textStyle: AppTypography.uiText(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: AppColors.forest,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        contentTextStyle: AppTypography.uiText(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
