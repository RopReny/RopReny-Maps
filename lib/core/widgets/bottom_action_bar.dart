import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Area tombol aksi utama yang menempel di bawah layar (05–08).
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child, this.header, this.footnote});

  final Widget child;

  /// Baris kecil di atas tombol (mis. "Pilihan Ideal Sistem").
  final Widget? header;

  /// Catatan kecil di bawah tombol.
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (header != null) ...[header!, const SizedBox(height: 8)],
              child,
              if (footnote != null) ...[
                const SizedBox(height: 8),
                Text(footnote!, textAlign: TextAlign.center, style: AppTypography.bodySm),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
