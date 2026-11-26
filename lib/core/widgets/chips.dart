import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

enum ChipTone { success, warning, danger, info, neutral }

/// Pil status kecil, mis. "Siap offline", "Tersimpan", "Proses".
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = ChipTone.neutral,
    this.icon,
    this.dot = false,
    this.onDark = false,
  });

  final String label;
  final ChipTone tone;
  final IconData? icon;
  final bool dot;

  /// Pil putih di atas foto/latar gelap.
  final bool onDark;

  (Color bg, Color fg) get _colors => switch (tone) {
    ChipTone.success => (AppColors.greenSoft, AppColors.green),
    ChipTone.warning => (AppColors.orangeSoft, AppColors.orangeInk),
    ChipTone.danger => (AppColors.redSoft, AppColors.red),
    ChipTone.info => (AppColors.navySoft, AppColors.navy),
    ChipTone.neutral => (AppColors.surfaceHigh, AppColors.inkVariant),
  };

  @override
  Widget build(BuildContext context) {
    var (bg, fg) = _colors;
    final textColor = onDark ? AppColors.ink : fg;
    if (onDark) bg = AppColors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.pill),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelMd.copyWith(fontSize: 12, letterSpacing: 0.2, color: textColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lencana jalur berwarna dengan huruf A/B/C, mis. "A · Jalur Lembanna".
class TrailBadge extends StatelessWidget {
  const TrailBadge({super.key, required this.kode, this.label, this.compact = false});

  final String kode;

  /// Teks setelah huruf; null = hanya "Jalur X".
  final String? label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.trail(kode);
    final text = label == null ? 'Jalur $kode' : '$kode · $label';
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: compact ? 3 : 5),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
      child: Text(
        text,
        style: AppTypography.labelMd.copyWith(fontSize: compact ? 11 : 12, color: AppColors.white, letterSpacing: 0.2),
      ),
    );
  }
}

/// Lingkaran huruf jalur (A/B/C) untuk legenda & peta.
class TrailDot extends StatelessWidget {
  const TrailDot({super.key, required this.kode, this.size = 22});

  final String kode;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: AppColors.trail(kode), borderRadius: BorderRadius.circular(6)),
      child: Text(
        kode,
        style: AppTypography.labelMd.copyWith(fontSize: size * 0.5, color: AppColors.white),
      ),
    );
  }
}

/// Label kecil berwarna untuk sub-judul eyebrow, mis. "● ANALISIS EKSPEDISI".
class EyebrowLabel extends StatelessWidget {
  const EyebrowLabel({super.key, required this.text, this.icon, this.color = AppColors.orangeInk, this.pill = false});

  final String text;
  final IconData? icon;
  final Color color;
  final bool pill;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Icon(icon, size: 16, color: color)
        else
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
          ),
        const SizedBox(width: 6),
        Text(text.toUpperCase(), style: AppTypography.labelSm.c(pill ? AppColors.heading : color)),
      ],
    );
    if (!pill) return row;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const BoxDecoration(color: AppColors.surfaceHigh, borderRadius: AppRadius.pill),
      child: row,
    );
  }
}
