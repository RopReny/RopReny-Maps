import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Pil "● LANGKAH 1 DARI 3".
class StepPill extends StatelessWidget {
  const StepPill({super.key, required this.langkah, this.icon});

  final int langkah;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: const BoxDecoration(color: AppColors.surfaceHigh, borderRadius: AppRadius.pill),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Icon(icon, size: 18, color: AppColors.heading, fill: 1)
          else
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
            ),
          const SizedBox(width: 8),
          Text(
            'LANGKAH $langkah DARI 3',
            style: AppTypography.labelMd.copyWith(color: AppColors.heading, letterSpacing: 0.8),
          ),
        ],
      ),
    );
  }
}

/// Indikator halaman: titik aktif memanjang.
class PageDots extends StatelessWidget {
  const PageDots({super.key, required this.aktif, this.jumlah = 3});

  final int aktif;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Halaman ${aktif + 1} dari $jumlah',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < jumlah; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == aktif ? 28 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == aktif ? AppColors.navy : AppColors.outlineVariant,
                borderRadius: AppRadius.pill,
              ),
            ),
        ],
      ),
    );
  }
}

/// Pil putih kecil dengan bayangan yang mengambang di atas ilustrasi.
class FloatingTag extends StatelessWidget {
  const FloatingTag({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: AppColors.softShadow,
      ),
      child: child,
    );
  }
}

/// Titik status hijau kecil.
class GreenDot extends StatelessWidget {
  const GreenDot({super.key, this.size = 8, this.color = AppColors.greenBright});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// Pil fitur abu-abu dengan ikon (mis. "GPS Satelit Multi-Band").
class FeaturePill extends StatelessWidget {
  const FeaturePill({super.key, required this.icon, required this.label, this.iconColor = AppColors.navy});

  final IconData icon;
  final String label;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(color: AppColors.surfaceHigh, borderRadius: AppRadius.pill),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label, style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.inkVariant)),
          ),
        ],
      ),
    );
  }
}
