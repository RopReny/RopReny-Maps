import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Kartu data: latar #F4F6F8, garis #E3E7EC, sudut 16.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.color = AppColors.card,
    this.onTap,
    this.borderColor = AppColors.border,
  });

  /// Kartu putih mengambang dengan bayangan lembut (dipakai di daftar gunung).
  const AppCard.white({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.borderColor = AppColors.border,
  }) : color = AppColors.white;

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final VoidCallback? onTap;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.card,
        boxShadow: color == AppColors.white ? AppColors.softShadow : null,
      ),
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Blok telemetri: label kecil kapital di atas, angka tebal + satuan di bawah.
class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.iconColor = AppColors.navy,
    this.caption,
    this.captionColor,
    this.large = false,
    this.color = AppColors.white,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final Color iconColor;
  final String? caption;
  final Color? captionColor;
  final bool large;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final valueStyle = large ? AppTypography.telemetryLg : AppTypography.telemetryMd;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.md)),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null && !large) ...[Icon(icon, size: 18, color: iconColor), const SizedBox(width: 8)],
              Expanded(
                child: Text(
                  large ? label.toUpperCase() : label,
                  style: large ? AppTypography.labelSm : AppTypography.bodySm.c(AppColors.telemetryGray),
                ),
              ),
              if (icon != null && large) Icon(icon, size: 18, color: iconColor),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: value, style: valueStyle),
                if (unit != null) TextSpan(text: ' $unit', style: AppTypography.bodySm.c(AppColors.telemetryGray)),
              ],
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 4),
            Text(caption!, style: AppTypography.bodySm.c(captionColor ?? AppColors.telemetryGray)),
          ],
        ],
      ),
    );
  }
}

/// Grid 2 kolom untuk MetricTile atau kartu lain.
class TwoColumnGrid extends StatelessWidget {
  const TwoColumnGrid({super.key, required this.children, this.gap = 10});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      if (i > 0) rows.add(SizedBox(height: gap));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: children[i]),
              SizedBox(width: gap),
              Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

/// Kotak info oranye lembut: ikon, judul tebal, dan penjelasan.
class InfoBanner extends StatelessWidget {
  const InfoBanner({super.key, required this.judul, required this.isi, this.ikon = Symbols.info, this.aksi});

  final String judul;
  final String isi;
  final IconData ikon;
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.orangeSoft.withValues(alpha: 0.55), borderRadius: AppRadius.card),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, color: AppColors.orangeInk, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: AppTypography.titleMd.copyWith(fontSize: 15, color: AppColors.ink)),
                const SizedBox(height: 4),
                Text(isi, style: AppTypography.bodySm.copyWith(color: AppColors.ink)),
                if (aksi != null) ...[const SizedBox(height: 10), aksi!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
