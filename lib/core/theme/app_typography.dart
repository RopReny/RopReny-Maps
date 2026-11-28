import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Skala tipografi dari DESIGN.md.
///
/// Plus Jakarta Sans untuk judul, Inter untuk isi dan telemetri.
/// Kedua font adalah variable font, jadi ketebalan diatur lewat sumbu `wght`
/// selain `fontWeight` agar konsisten di semua platform.
abstract final class AppTypography {
  static const heading = 'PlusJakartaSans';
  static const body = 'Inter';

  static TextStyle _style(
    String family,
    double size,
    int weight,
    double lineHeight,
    double letterSpacingEm, {
    Color color = AppColors.ink,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: FontWeight.values[(weight ~/ 100) - 1],
      fontVariations: [FontVariation.weight(weight.toDouble())],
      height: lineHeight / size,
      letterSpacing: size * letterSpacingEm,
      color: color,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  // Judul — Plus Jakarta Sans
  static final displayLg = _style(heading, 34, 800, 40, -0.02, color: AppColors.heading);
  static final headlineLg = _style(heading, 30, 700, 38, -0.02, color: AppColors.heading);
  static final headlineMd = _style(heading, 24, 700, 32, -0.015, color: AppColors.heading);
  static final headlineSm = _style(heading, 18, 600, 24, -0.01, color: AppColors.heading);
  static final titleMd = _style(heading, 16, 700, 22, -0.01, color: AppColors.heading);

  // Isi — Inter
  static final bodyLg = _style(body, 16, 400, 24, -0.011, color: AppColors.inkVariant);
  static final bodyMd = _style(body, 14, 400, 20, -0.006, color: AppColors.inkVariant);
  static final bodySm = _style(body, 12, 400, 16, 0, color: AppColors.inkVariant);

  // Telemetri — angka tabular
  static final telemetryLg = _style(body, 28, 600, 32, -0.02, color: AppColors.ink, tabular: true);
  static final telemetryMd = _style(body, 20, 600, 24, -0.01, color: AppColors.ink, tabular: true);
  static final telemetrySm = _style(body, 16, 600, 20, -0.01, color: AppColors.ink, tabular: true);

  // Label — huruf biasa (bukan kapital), tanpa spasi huruf tambahan
  static final labelMd = _style(body, 12, 600, 16, 0, color: AppColors.ink);
  static final labelSm = _style(body, 12, 500, 16, 0, color: AppColors.telemetryGray);

  static TextTheme textTheme() => TextTheme(
    displayLarge: displayLg,
    headlineLarge: headlineLg,
    headlineMedium: headlineMd,
    headlineSmall: headlineSm,
    titleLarge: headlineSm,
    titleMedium: titleMd,
    titleSmall: labelMd.copyWith(fontFamily: heading),
    bodyLarge: bodyLg,
    bodyMedium: bodyMd,
    bodySmall: bodySm,
    labelLarge: labelMd.copyWith(fontSize: 14),
    labelMedium: labelMd,
    labelSmall: labelSm,
  );
}

extension TextStyleX on TextStyle {
  /// Mengubah ketebalan sekaligus sumbu `wght` variable font.
  TextStyle w(int weight) => copyWith(
    fontWeight: FontWeight.values[(weight ~/ 100) - 1],
    fontVariations: [FontVariation.weight(weight.toDouble())],
  );

  TextStyle c(Color color) => copyWith(color: color);
}
