import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';
import 'transisi_halus.dart';

/// ThemeData terpusat RopReny Maps (tema terang "Alpine Utility").
abstract final class AppTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.navy,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.navySoft,
      onPrimaryContainer: AppColors.heading,
      secondary: AppColors.orange,
      onSecondary: AppColors.white,
      secondaryContainer: AppColors.orangeSoft,
      onSecondaryContainer: AppColors.orangeInk,
      tertiary: AppColors.green,
      onTertiary: AppColors.white,
      error: AppColors.red,
      onError: AppColors.white,
      errorContainer: AppColors.redSoft,
      onErrorContainer: Color(0xFF93000A),
      surface: AppColors.white,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.inkVariant,
      surfaceContainerLowest: AppColors.white,
      surfaceContainerLow: AppColors.card,
      surfaceContainer: Color(0xFFECEEF0),
      surfaceContainerHigh: AppColors.surfaceHigh,
      surfaceContainerHighest: AppColors.surfaceHighest,
      outline: AppColors.outline,
      outlineVariant: AppColors.border,
      shadow: AppColors.navy,
      inverseSurface: Color(0xFF2D3133),
      onInverseSurface: Color(0xFFEFF1F3),
      inversePrimary: Color(0xFFADC8F5),
    );

    final textTheme = AppTypography.textTheme();
    const buttonShape = RoundedRectangleBorder(borderRadius: AppRadius.button);
    const minButton = Size(AppSpacing.touch, AppSpacing.touch);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: AppTypography.body,
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      pageTransitionsTheme: temaTransisiHalus,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.headlineSm,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: AppColors.white,
          minimumSize: minButton,
          shape: buttonShape,
          textStyle: AppTypography.bodyLg.w(600),
          elevation: 0,
        ).copyWith(overlayColor: const WidgetStatePropertyAll(AppColors.navyPressed)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.surfaceHigh,
          foregroundColor: AppColors.navy,
          minimumSize: minButton,
          shape: buttonShape,
          elevation: 0,
          textStyle: AppTypography.labelMd.copyWith(fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.navy,
          minimumSize: minButton,
          shape: buttonShape,
          side: const BorderSide(color: AppColors.border),
          textStyle: AppTypography.labelMd.copyWith(fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.inkVariant,
          minimumSize: const Size(48, 48),
          textStyle: AppTypography.labelMd.copyWith(fontSize: 14),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.navy, minimumSize: const Size(48, 48)),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(color: AppColors.border),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.white,
        selectedColor: AppColors.navy,
        labelStyle: AppTypography.bodyMd.w(500).c(AppColors.ink),
        secondaryLabelStyle: AppTypography.bodyMd.w(500).c(AppColors.white),
        checkmarkColor: AppColors.white,
        side: const BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.all(AppSpacing.md),
        hintStyle: AppTypography.bodyLg.copyWith(color: AppColors.telemetryGray),
        border: const OutlineInputBorder(
          borderRadius: AppRadius.button,
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.button,
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadius.button,
          borderSide: BorderSide(color: AppColors.navy, width: 1.5),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(AppColors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.navy : AppColors.outlineVariant,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.navy,
        thumbColor: AppColors.navy,
        inactiveTrackColor: AppColors.surfaceHigh,
        valueIndicatorColor: AppColors.navy,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.navy,
        linearTrackColor: AppColors.surfaceHigh,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.sheet),
        showDragHandle: true,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: AppTypography.bodyMd.copyWith(color: AppColors.white),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(AppRadius.md))),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.navySoft,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => AppTypography.labelMd.copyWith(
            overflow: TextOverflow.visible,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? AppColors.navy : AppColors.telemetryGray,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected) ? AppColors.navy : AppColors.telemetryGray,
          ),
        ),
      ),
    );
  }
}
