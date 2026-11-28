import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/jalur.dart';

/// Daftar pos berurutan dengan garis waktu tipis (layar 06): titik kecil + garis di kiri, teks tanpa kartu.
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
                  width: 20,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      if (i < pos.length - 1)
                        Positioned(top: 14, bottom: 0, child: Container(width: 2, color: AppColors.border)),
                      _Titik(jenis: p.jenis),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md + 4),
                    child: _IsiPos(pos: p),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Titik extends StatelessWidget {
  const _Titik({required this.jenis});

  final JenisPos jenis;

  @override
  Widget build(BuildContext context) {
    final (warna, penuh) = switch (jenis) {
      JenisPos.basecamp => (AppColors.navy, true),
      JenisPos.puncak => (AppColors.red, true),
      JenisPos.sumberAir => (AppColors.water, true),
      JenisPos.bahaya => (AppColors.red, false),
      JenisPos.titikTemu || JenisPos.persimpangan => (AppColors.navy, false),
      _ => (AppColors.outlineVariant, false),
    };
    return Container(
      width: 12,
      height: 12,
      margin: const EdgeInsets.only(top: 5),
      decoration: BoxDecoration(
        color: penuh ? warna : AppColors.white,
        shape: BoxShape.circle,
        border: Border.all(color: warna, width: 2),
      ),
    );
  }
}

class _IsiPos extends StatelessWidget {
  const _IsiPos({required this.pos});

  final PosPendakian pos;

  @override
  Widget build(BuildContext context) {
    final puncak = pos.jenis == JenisPos.puncak;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(pos.nama, style: AppTypography.bodyLg.w(puncak ? 600 : 500).c(AppColors.ink))),
            const SizedBox(width: AppSpacing.sm),
            Text(
              Fmt.mdpl(pos.elevasi),
              style: AppTypography.bodyMd.c(AppColors.telemetryGray).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        if (pos.subjudul != null) Text(pos.subjudul!, style: AppTypography.bodyMd.w(500).c(AppColors.inkVariant)),
        const SizedBox(height: 2),
        Text(pos.deskripsi, style: AppTypography.bodyMd.copyWith(height: 1.45)),
        if (pos.tags.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(spacing: 12, runSpacing: 4, children: [for (final t in pos.tags) _Tag(tag: t)]),
        ],
      ],
    );
  }
}

/// Keterangan pos: titik berwarna sesuai nada + teks (bukan pil berwarna).
class _Tag extends StatelessWidget {
  const _Tag({required this.tag});

  final TagPos tag;

  @override
  Widget build(BuildContext context) {
    final warna = switch (tag.nada) {
      NadaTag.hati => AppColors.orangeInk,
      NadaTag.sukses => AppColors.green,
      NadaTag.info => AppColors.navy,
      NadaTag.netral => AppColors.outline,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: warna, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(tag.label, style: AppTypography.bodySm.w(500).c(AppColors.inkVariant)),
      ],
    );
  }
}
