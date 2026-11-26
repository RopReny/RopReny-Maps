import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Tombol aksi utama: navy, tinggi 56, sudut 16.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.trailingIcon,
    this.color = AppColors.navy,
    this.height = AppSpacing.touch,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.button,
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.18), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(backgroundColor: color),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leadingIcon != null) ...[Icon(leadingIcon, size: 22), const SizedBox(width: 12)],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.headlineSm.c(AppColors.white),
                ),
              ),
              if (trailingIcon != null) ...[const SizedBox(width: 10), Icon(trailingIcon, size: 22)],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol sekunder abu-abu (mis. "Perbarui Peta", "Unduh (52 MB)").
class SoftButton extends StatelessWidget {
  const SoftButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.expand = false,
    this.foreground = AppColors.navy,
    this.background = AppColors.surfaceHigh,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool expand;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: background,
      borderRadius: AppRadius.button,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppRadius.button,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.touch),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: expand ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
              children: [
                if (icon != null) ...[Icon(icon, size: 20, color: foreground), const SizedBox(width: 8)],
                Flexible(
                  fit: expand ? FlexFit.tight : FlexFit.loose,
                  child: Text(
                    label,
                    style: AppTypography.labelMd.copyWith(fontSize: 13, color: foreground, letterSpacing: 0.2),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  Icon(trailingIcon, size: 20, color: foreground),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}

/// Tombol baris putih berbingkai, untuk aksi lanjutan (mis. "Bandingkan 3 Jalur").
class OutlineRowButton extends StatelessWidget {
  const OutlineRowButton({super.key, required this.label, required this.icon, required this.onPressed, this.iconColor});

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.button,
        side: BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onPressed,
        customBorder: const RoundedRectangleBorder(borderRadius: AppRadius.button),
        child: SizedBox(
          height: AppSpacing.touch,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: iconColor ?? AppColors.navy),
              const SizedBox(width: 10),
              Text(label, style: AppTypography.labelMd.copyWith(fontSize: 14, color: AppColors.navy)),
            ],
          ),
        ),
      ),
    );
  }
}
