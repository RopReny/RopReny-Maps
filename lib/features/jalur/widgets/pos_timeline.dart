import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/jalur.dart';

/// Daftar pos berurutan dengan garis waktu vertikal (layar 06).
class PosTimeline extends StatelessWidget {
  const PosTimeline({super.key, required this.pos});

  final List<PosPendakian> pos;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (i, p) in pos.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 44,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      Positioned(
                        top: i == 0 ? 22 : 0,
                        bottom: i == pos.length - 1 ? null : 0,
                        height: i == pos.length - 1 ? 22 : null,
                        child: Container(width: 2, color: AppColors.border),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: _PosIcon(jenis: p.jenis),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _PosCard(pos: p),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PosIcon extends StatelessWidget {
  const _PosIcon({required this.jenis});

  final JenisPos jenis;

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = switch (jenis) {
      JenisPos.basecamp => (Symbols.roofing, AppColors.navy, AppColors.white),
      JenisPos.pos => (Symbols.forest, AppColors.surfaceHigh, AppColors.navy),
      JenisPos.sumberAir => (Symbols.water_drop, AppColors.orange, AppColors.white),
      JenisPos.persimpangan => (Symbols.alt_route, AppColors.surfaceHigh, AppColors.navy),
      JenisPos.titikTemu => (Symbols.hub, AppColors.navy, AppColors.white),
      JenisPos.puncak => (Symbols.flag, AppColors.red, AppColors.white),
      JenisPos.camp => (Symbols.camping, AppColors.earth, AppColors.white),
      JenisPos.shelter => (Symbols.cottage, AppColors.surfaceHigh, AppColors.navy),
      JenisPos.sinyal => (Symbols.signal_cellular_alt, AppColors.surfaceHigh, AppColors.green),
      JenisPos.bahaya => (Symbols.warning, AppColors.red, AppColors.white),
      JenisPos.pemandangan => (Symbols.photo_camera, AppColors.surfaceHigh, AppColors.navy),
    };
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.white, width: 3),
      ),
      child: Icon(icon, color: fg, size: 20, fill: 1),
    );
  }
}

class _PosCard extends StatelessWidget {
  const _PosCard({required this.pos});

  final PosPendakian pos;

  @override
  Widget build(BuildContext context) {
    final puncak = pos.jenis == JenisPos.puncak;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(pos.nama, style: AppTypography.titleMd)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: puncak ? AppColors.navy : AppColors.surfaceHigh,
                  borderRadius: AppRadius.pill,
                ),
                child: Text(
                  Fmt.mdpl(pos.elevasi),
                  style: AppTypography.labelMd.copyWith(
                    fontSize: 12,
                    letterSpacing: 0,
                    color: puncak ? AppColors.white : AppColors.inkVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          if (pos.subjudul != null) ...[
            const SizedBox(height: 2),
            Text(
              pos.subjudul!,
              style: AppTypography.labelMd.copyWith(
                letterSpacing: 0,
                color: puncak ? AppColors.red : AppColors.orangeInk,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(pos.deskripsi, style: AppTypography.bodyMd.copyWith(height: 1.45)),
          if (pos.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final t in pos.tags) _Tag(tag: t)]),
          ],
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.tag});

  final TagPos tag;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tag.nada) {
      NadaTag.hati => (AppColors.orangeSoft, AppColors.orangeInk),
      NadaTag.sukses => (AppColors.greenSoft, AppColors.green),
      NadaTag.info => (AppColors.navySoft, AppColors.navy),
      NadaTag.netral => (AppColors.white, AppColors.inkVariant),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: tag.nada == NadaTag.netral ? Border.all(color: AppColors.border) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(tag.ikon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(tag.label, style: AppTypography.labelMd.copyWith(fontSize: 12, letterSpacing: 0, color: fg)),
        ],
      ),
    );
  }
}
