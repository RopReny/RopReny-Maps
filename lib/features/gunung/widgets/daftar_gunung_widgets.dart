import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../data/models/gunung.dart';
import 'gunung_cards.dart';

/// Warna lencana ketinggian: makin tinggi makin gelap.
Color warnaKetinggian(int m) => switch (m) {
  >= 3500 => const Color(0xFF0B1F3A),
  >= 3000 => AppColors.navy,
  >= 2500 => const Color(0xFF2F5A8A),
  >= 2000 => const Color(0xFF3F7D6E),
  _ => const Color(0xFF5E8C4A),
};

String _lokasi(Gunung g) => g.wilayah == '-' ? g.provinsi : '${g.wilayah}, ${g.provinsi}';

/// Baris satu gunung (dipakai di dalam GrupDaftar): nama, ketinggian & lokasi, status data, tombol unduh.
class BarisGunung extends ConsumerWidget {
  const BarisGunung({super.key, required this.gunung, required this.onTap});

  final Gunung gunung;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = gunung;
    final status = [
      g.adaDataJalur ? '${g.jumlahJalur} jalur' : 'Peta dasar',
      if (g.siapOffline) 'tersimpan offline',
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, 12, AppSpacing.xs, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.nama, style: AppTypography.bodyLg.w(600).c(AppColors.ink)),
                    const SizedBox(height: 2),
                    Text(
                      '${g.ketinggian <= 0 ? '—' : Fmt.mdpl(g.ketinggian)} · ${_lokasi(g)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMd,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status,
                      style: AppTypography.bodySm.w(500).c(g.adaDataJalur ? AppColors.green : AppColors.telemetryGray),
                    ),
                  ],
                ),
              ),
              _TombolUnduh(gunung: g),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol unduh di kanan baris: unduh / progres / sudah tersimpan.
class _TombolUnduh extends ConsumerWidget {
  const _TombolUnduh({required this.gunung});

  final Gunung gunung;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = gunung;
    if (g.status == StatusPaket.mengunduh || g.status == StatusPaket.dijeda) {
      return SizedBox(
        width: AppSpacing.touch,
        height: AppSpacing.touch,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: CircularProgressIndicator(
            value: g.progres > 0 ? g.progres : null,
            strokeWidth: 2.5,
            semanticsLabel: 'Mengunduh paket peta ${g.nama}',
          ),
        ),
      );
    }
    if (g.siapOffline) {
      return const SizedBox(
        width: AppSpacing.touch,
        height: AppSpacing.touch,
        child: Icon(Symbols.check_circle, color: AppColors.green, size: 22, semanticLabel: 'Peta tersimpan offline'),
      );
    }
    return IconButton(
      tooltip: 'Unduh peta ${g.nama} (± ${g.ukuranPaketMb} MB)',
      onPressed: () => unduhPaket(context, ref, g.id),
      icon: const Icon(Symbols.download, color: AppColors.navy, size: 22),
      style: IconButton.styleFrom(fixedSize: const Size(AppSpacing.touch, AppSpacing.touch)),
    );
  }
}

/// Judul kelompok pulau di daftar: nama di kiri, jumlah di kanan.
class JudulPulau extends StatelessWidget {
  const JudulPulau({super.key, required this.pulau, required this.jumlah});

  final String pulau;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    final gaya = AppTypography.bodyMd.w(600).c(AppColors.telemetryGray);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.lg, AppSpacing.xs, AppSpacing.sm),
      child: Row(
        children: [
          Expanded(child: Semantics(header: true, child: Text(pulau, style: gaya))),
          Text('$jumlah gunung', style: AppTypography.bodyMd.c(AppColors.telemetryGray)),
        ],
      ),
    );
  }
}
