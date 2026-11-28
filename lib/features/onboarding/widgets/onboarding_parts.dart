import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

/// Penanda langkah polos, mis. "1 dari 3".
class StepPill extends StatelessWidget {
  const StepPill({super.key, required this.langkah});

  final int langkah;

  @override
  Widget build(BuildContext context) =>
      Text('$langkah dari 3', style: AppTypography.bodyMd.w(500).c(AppColors.telemetryGray));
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
              width: i == aktif ? 20 : 6,
              height: 6,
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
