import 'package:flutter/material.dart';

/// The night world, which lists, sheets and settings sit on. Screens about one
/// subject use its `World` instead.
class AppColors {
  // Surfaces, darkest first
  static const background = Color(0xFF10120C);
  static const surface = Color(0xFF1E2118);
  static const surfaceLight = Color(0xFF2F3326);
  static const border = Color(0xFF2F3326);
  static const borderLight = Color(0xFF454B37);

  // Accent: the pet, the main action and what is done
  static const accent = Color(0xFFCDFF00);
  static const accentDim = Color(0xFF454B37);

  // Text
  static const textPrimary = Color(0xFFF7F8EE);
  static const textSecondary = Color(0xFFC6CAB9);
  static const textTertiary = Color(0xFFB1B5A3);

  // Meaning
  static const success = accent;
  static const warning = Color(0xFFFFD25E);
  static const error = Color(0xFFFF7A6B);
  static const info = Color(0xFF4FBBFF);
  static const water = Color(0xFF4FBBFF);
  static const food = Color(0xFFFF8A4C);
  static const mood = Color(0xFFFBE6B0);
  static const sleep = Color(0xFFFF9DBE);
}

/// Digits of equal width, so numbers don't jump as they change.
const tabularFigures = [FontFeature.tabularFigures()];

class AppTheme {
  static const _font = 'Zain';

  static TextStyle _style(double size, FontWeight weight, [Color? color]) =>
      TextStyle(
        fontFamily: _font,
        fontSize: size,
        fontWeight: weight,
        color: color ?? AppColors.textPrimary,
      );

  /// Arabic needs taller lines for its dots and marks.
  static TextTheme _textTheme(bool isArabic) {
    final body = isArabic ? 1.5 : 1.3;
    TextStyle text(double size, FontWeight weight, double height, [Color? c]) =>
        _style(size, weight, c).copyWith(height: height);
    return TextTheme(
      headlineLarge: text(38, FontWeight.w800, isArabic ? 1.3 : 1),
      titleLarge: text(26, FontWeight.w800, isArabic ? 1.35 : 1.1),
      titleMedium: text(20, FontWeight.w800, 1.3),
      titleSmall: text(18, FontWeight.w700, 1.3),
      bodyLarge: text(20, FontWeight.w400, body),
      bodyMedium: text(18, FontWeight.w400, body),
      bodySmall: text(17, FontWeight.w400, body, AppColors.textSecondary),
      labelLarge: text(18, FontWeight.w700, 1.3),
      labelSmall: text(15, FontWeight.w400, 1.3, AppColors.textSecondary),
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
        titleTextStyle: _style(28, FontWeight.w800),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
        titleTextStyle: _style(26, FontWeight.w800),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLight,
        // Not the outline kind, whose label sits across the edge of the fill.
        border: UnderlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide.none,
        ),
        focusedBorder: UnderlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: AppColors.accent, width: 2),
        ),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        hintStyle: const TextStyle(color: AppColors.textTertiary),
        helperStyle: _style(16, FontWeight.w400, AppColors.textTertiary),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 16,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          minimumSize: const Size(0, 60),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          textStyle: _style(22, FontWeight.w800),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: _style(19, FontWeight.w700),
        ),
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
          17,
          FontWeight.w700,
          AppColors.background,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.accentDim,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        labelStyle: const TextStyle(color: AppColors.textPrimary),
        secondaryLabelStyle: const TextStyle(color: AppColors.background),
        checkmarkColor: AppColors.accent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF3A4030),
        contentTextStyle: _style(20, FontWeight.w700),
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.background,
        modalBarrierColor: Color(0xB80A0C08),
        dragHandleColor: AppColors.borderLight,
        dragHandleSize: Size(44, 5),
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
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
        labelStyle: _style(18, FontWeight.w800),
        unselectedLabelStyle: _style(18, FontWeight.w400),
      ),
      listTileTheme: const ListTileThemeData(
        textColor: AppColors.textPrimary,
        iconColor: AppColors.textSecondary,
      ),
      iconTheme: const IconThemeData(color: AppColors.textSecondary),
    );
  }
}
