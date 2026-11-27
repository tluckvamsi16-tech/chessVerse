import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Material 3 themes for ChessVerse (dark by default).
abstract final class AppTheme {
  static const _font = 'Poppins';

  static ThemeData dark() => _build(Brightness.dark);
  static ThemeData light() => _build(Brightness.light);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final fg = dark ? const Color(0xFFF2F1EE) : const Color(0xFF16140F);
    final muted = dark ? AppColors.textMutedDark : AppColors.textMutedLight;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: b,
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      secondary: AppColors.cyan,
      tertiary: AppColors.pink,
      error: AppColors.danger,
      surface: dark ? AppColors.surfaceDark : AppColors.surfaceLight,
      onSurface: fg,
      onSurfaceVariant: muted,
      outlineVariant: (dark ? Colors.white : Colors.black).withValues(alpha: 0.08),
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: b,
      fontFamily: _font,
      scaffoldBackgroundColor: dark ? AppColors.bgDark : AppColors.bgLight,
      splashFactory: InkSparkle.splashFactory,
    );
    final t = base.textTheme.apply(fontFamily: _font, bodyColor: fg, displayColor: fg);
    return base.copyWith(
      textTheme: t.copyWith(
        headlineLarge: t.headlineLarge?.copyWith(fontSize: 30, fontWeight: FontWeight.w600, letterSpacing: -0.8),
        headlineMedium: t.headlineMedium?.copyWith(fontSize: 26, fontWeight: FontWeight.w600, letterSpacing: -0.6),
        headlineSmall: t.headlineSmall?.copyWith(fontSize: 21, fontWeight: FontWeight.w600, letterSpacing: -0.3),
        titleLarge: t.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: -0.2),
        titleMedium: t.titleMedium?.copyWith(fontSize: 15.5, fontWeight: FontWeight.w600),
        titleSmall: t.titleSmall?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        bodyLarge: t.bodyLarge?.copyWith(fontSize: 15.5, height: 1.5),
        bodyMedium: t.bodyMedium?.copyWith(fontSize: 14, height: 1.45),
        bodySmall: t.bodySmall?.copyWith(fontSize: 12.5, height: 1.4, color: muted),
        labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        labelSmall: t.labelSmall?.copyWith(color: muted, letterSpacing: 0.2),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(fontFamily: _font, fontSize: 17, fontWeight: FontWeight.w600, color: fg),
        foregroundColor: fg,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        height: 66,
        indicatorColor: AppColors.primary.withValues(alpha: 0.16),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
              size: 23,
              color: s.contains(WidgetState.selected) ? AppColors.primary : muted,
            )),
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
              fontFamily: _font,
              fontSize: 10.5,
              fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
              color: s.contains(WidgetState.selected) ? AppColors.primary : muted,
            )),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: dark ? AppColors.surfaceDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w600, fontSize: 14.5),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: fg,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.12)),
          textStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w500, fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: fg)),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.08)),
        backgroundColor: Colors.transparent,
        selectedColor: AppColors.primary.withValues(alpha: 0.18),
        checkmarkColor: AppColors.primary,
        labelStyle: TextStyle(fontFamily: _font, fontWeight: FontWeight.w500, fontSize: 13, color: fg),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: AppColors.primary.withValues(alpha: 0.18),
          selectedForegroundColor: AppColors.primary,
          side: BorderSide(color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.12)),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.onPrimary : null),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : null),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: (dark ? Colors.white : Colors.black).withValues(alpha: 0.08),
      ),
      sliderTheme: const SliderThemeData(activeTrackColor: AppColors.primary, thumbColor: AppColors.primary),
      listTileTheme: ListTileThemeData(iconColor: muted, contentPadding: const EdgeInsets.symmetric(horizontal: 16)),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? AppColors.surfaceDark2 : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? AppColors.surfaceDark : Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        showDragHandle: true,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? AppColors.surfaceDark2 : const Color(0xFF1D1F25),
        contentTextStyle: const TextStyle(fontFamily: _font, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: (dark ? Colors.white : Colors.black).withValues(alpha: 0.04),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: muted,
        indicatorColor: AppColors.primary,
        labelStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w600, fontSize: 14),
        unselectedLabelStyle: const TextStyle(fontFamily: _font, fontWeight: FontWeight.w500, fontSize: 14),
      ),
      dividerTheme: DividerThemeData(color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.06)),
    );
  }
}
