import 'package:flutter/material.dart';

class AppColors {
  // Minimal White & Black Monochrome Base + Semantic Green/Red Accents
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color canvas = Color(0xFFFAFAFA);
  static const Color subtleSurface = Color(0xFFF4F4F5);
  static const Color border = Color(0xFFE4E4E7);
  static const Color strongBorder = Color(0xFFD4D4D8);
  static const Color pureBlack = Color(0xFF09090B);
  static const Color charcoal = Color(0xFF18181B);
  static const Color secondaryText = Color(0xFF52525B);
  static const Color mutedText = Color(0xFF71717A);

  // Semantic Green & Red Tokens
  static const Color successGreen = Color(0xFF16A34A);
  static const Color successGreenDark = Color(0xFF15803D);
  static const Color successGreenBg = Color(0xFFDCFCE7);
  static const Color successGreenBorder = Color(0xFF86EFAC);

  static const Color errorRed = Color(0xFFDC2626);
  static const Color errorRedDark = Color(0xFFB91C1C);
  static const Color errorRedBg = Color(0xFFFEE2E2);
  static const Color errorRedBorder = Color(0xFFFCA5A5);

  // Legacy aliases
  static const Color primaryOrange = pureBlack;
  static const Color primaryAmber = charcoal;
  static const Color darkBackground = canvas;
  static const Color darkCard = pureWhite;
  static const Color darkSurface = subtleSurface;

  static const Color statusNew = pureBlack;
  static const Color statusPreparing = charcoal;
  static const Color statusReady = successGreen;
  static const Color statusOut = pureBlack;
  static const Color statusDelivered = successGreen;
  static const Color statusCancelled = errorRed;

  static const Color vegGreen = successGreen;
  static const Color nonVegRed = errorRed;
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: AppColors.pureBlack,
        secondary: AppColors.charcoal,
        surface: AppColors.pureWhite,
        onPrimary: AppColors.pureWhite,
        onSecondary: AppColors.pureWhite,
        onSurface: AppColors.pureBlack,
        outline: AppColors.border,
        error: AppColors.errorRed,
      ),
      scaffoldBackgroundColor: AppColors.canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.pureWhite,
        foregroundColor: AppColors.pureBlack,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.pureBlack),
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.pureBlack,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.pureWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.pureWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
        titleTextStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.pureBlack,
        ),
        contentTextStyle: const TextStyle(
          fontSize: 14,
          color: AppColors.secondaryText,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.pureWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.pureBlack,
          foregroundColor: AppColors.pureWhite,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.pureBlack,
          backgroundColor: AppColors.pureWhite,
          side: const BorderSide(color: AppColors.strongBorder, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.pureBlack,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.pureBlack,
        foregroundColor: AppColors.pureWhite,
        elevation: 2,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.pureWhite,
        selectedItemColor: AppColors.pureBlack,
        unselectedItemColor: AppColors.mutedText,
        selectedLabelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.pureWhite;
          return AppColors.mutedText;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.pureBlack;
          return AppColors.border;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.pureWhite,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.pureBlack, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.errorRed, width: 1.2),
        ),
        labelStyle: const TextStyle(color: AppColors.secondaryText, fontSize: 13),
        hintStyle: const TextStyle(color: AppColors.mutedText, fontSize: 13),
        prefixIconColor: AppColors.secondaryText,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.subtleSurface,
        selectedColor: AppColors.pureBlack,
        secondarySelectedColor: AppColors.pureBlack,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        labelStyle: const TextStyle(color: AppColors.pureBlack, fontWeight: FontWeight.w500),
        secondaryLabelStyle: const TextStyle(color: AppColors.pureWhite, fontWeight: FontWeight.w600),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.pureBlack,
        contentTextStyle: const TextStyle(color: AppColors.pureWhite, fontWeight: FontWeight.w500),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.pureWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
    );
  }

  static ThemeData get darkTheme => lightTheme;
}