import 'package:flutter/material.dart';

/// One neutral ramp, three text roles and one accent. Colour outside the
/// accent always means something: water, sleep, a warning.
class AppColors {
  // Surfaces, darkest first
  static const background = Color(0xFF0F100F);
  static const surface = Color(0xFF191A19);
  static const surfaceLight = Color(0xFF242624);
  static const border = Color(0x17EDEEEA);
  static const borderLight = Color(0x29EDEEEA);

  // Accent: the primary action, the selection, or the one number that matters
  static const accent = Color(0xFFCDFF00);
  static const accentDim = Color(0x24CDFF00);

  // Text
  static const textPrimary = Color(0xFFEDEEEA);
  static const textSecondary = Color(0xFFA7A9A4);
  static const textTertiary = Color(0xFF868983);

  // Meaning
  static const success = Color(0xFF4CC38A);
  static const warning = Color(0xFFE0A93B);
  static const error = Color(0xFFE5575B);
  static const info = Color(0xFF6BAFD6);
  static const water = Color(0xFF5DBBE0);
  static const food = Color(0xFFE58B6B);
  static const mood = Color(0xFFA99BE0);
  static const sleep = Color(0xFF7FA6E8);
}

/// Digits of equal width, so numbers don't jump as they change.
const tabularFigures = [FontFeature.tabularFigures()];

class AppTheme {
  static const _font = 'IBMPlexSansArabic';

  static TextStyle _style(double size, FontWeight weight, [Color? color]) =>
      TextStyle(
        fontFamily: _font,
        fontSize: size,
        fontWeight: weight,
        color: color ?? AppColors.textPrimary,
      );

  /// Arabic needs taller lines for its dots and marks.
  static TextTheme _textTheme(bool isArabic) {
    final body = isArabic ? 1.6 : 1.45;
    TextStyle text(double size, FontWeight weight, double height, [Color? c]) =>
        _style(size, weight, c).copyWith(height: height);
    return TextTheme(
      headlineLarge: text(28, FontWeight.w600, 1.3),
      titleLarge: text(20, FontWeight.w600, 1.35),
      titleMedium: text(16, FontWeight.w600, 1.4),
      titleSmall: text(14, FontWeight.w500, 1.4),
      bodyLarge: text(16, FontWeight.w400, body),
      bodyMedium: text(14, FontWeight.w400, body),
      bodySmall: text(13, FontWeight.w400, body, AppColors.textSecondary),
      labelLarge: text(14, FontWeight.w500, 1.4),
      labelSmall: text(12, FontWeight.w400, 1.4, AppColors.textSecondary),
    );
  }

  static ThemeData dark({bool isArabic = true}) {
    final textTheme = _textTheme(isArabic);

    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: _font,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        onPrimary: AppColors.background,
        secondary: AppColors.accent,
        onSecondary: AppColors.background,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        outline: AppColors.border,
        outlineVariant: AppColors.borderLight,
        error: AppColors.error,
        onError: Colors.white,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: _style(18, FontWeight.w600),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: _style(18, FontWeight.w600),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLight,
        // Not the outline kind, whose label sits across the edge of the fill.
        border: UnderlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: UnderlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accent, width: 2),
        ),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        hintStyle: const TextStyle(color: AppColors.textTertiary),
        helperStyle: _style(13, FontWeight.w400, AppColors.textTertiary),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: _style(15, FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.background,
        elevation: 0,
        shape: CircleBorder(),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.accent;
          return AppColors.textTertiary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.accentDim;
          return AppColors.surfaceLight;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.accent,
        inactiveTrackColor: AppColors.surfaceLight,
        thumbColor: AppColors.accent,
        overlayColor: AppColors.accentDim,
        valueIndicatorColor: AppColors.accent,
        valueIndicatorTextStyle: _style(
          13,
          FontWeight.w500,
          AppColors.background,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.accentDim,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: const TextStyle(color: AppColors.textPrimary),
        secondaryLabelStyle: const TextStyle(color: AppColors.background),
        checkmarkColor: AppColors.accent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceLight,
        contentTextStyle: _style(14, FontWeight.w400),
        actionTextColor: AppColors.accent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.accent,
        unselectedLabelColor: AppColors.textSecondary,
        indicatorColor: AppColors.accent,
        dividerColor: AppColors.border,
        labelStyle: _style(14, FontWeight.w600),
        unselectedLabelStyle: _style(14, FontWeight.w400),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: AppColors.background,
        elevation: 0,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? AppColors.accent
                : AppColors.textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? _style(12, FontWeight.w500)
              : _style(12, FontWeight.w400, AppColors.textSecondary),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        textColor: AppColors.textPrimary,
        iconColor: AppColors.textSecondary,
      ),
      iconTheme: const IconThemeData(color: AppColors.textSecondary),
    );
  }
}
