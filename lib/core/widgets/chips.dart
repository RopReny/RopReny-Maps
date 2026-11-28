import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum ChipTone { success, warning, danger, info, neutral }

/// Status kecil, mis. "Siap offline": titik berwarna + teks di latar netral (warna tidak berdiri sendiri).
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
    final (_, fg) = _colors;
    final netral = tone == ChipTone.neutral;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: onDark ? AppColors.white : AppColors.card,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!netral || dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySm.w(500).c(onDark ? AppColors.ink : (netral ? AppColors.inkVariant : fg)),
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
        style: AppTypography.labelMd.copyWith(fontSize: compact ? 11 : 12, color: AppColors.white),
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

/// Label kecil di atas judul: teks abu-abu polos (tanpa titik, huruf kapital, atau pil).
class EyebrowLabel extends StatelessWidget {
  const EyebrowLabel({super.key, required this.text, this.icon, this.color = AppColors.orangeInk, this.pill = false});

  final String text;
  final IconData? icon;
  final Color color;
  final bool pill;

  @override
  Widget build(BuildContext context) => Text(text, style: AppTypography.bodyMd.w(500).c(AppColors.telemetryGray));
}
