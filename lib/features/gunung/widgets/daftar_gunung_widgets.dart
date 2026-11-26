import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/chips.dart';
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

String _lokasi(Gunung g) => g.wilayah == '-' ? g.provinsi : '${g.wilayah} · ${g.provinsi}';

/// Baris ringkas satu gunung: lencana ketinggian, nama, lokasi, status data & tombol unduh.
class BarisGunung extends ConsumerWidget {
  const BarisGunung({super.key, required this.gunung, required this.onTap});

  final Gunung gunung;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = gunung;
    final ribu = g.ketinggian ~/ 1000;
    final sisa = (g.ketinggian % 1000).toString().padLeft(3, '0');
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: g.adaDataJalur ? AppColors.green.withValues(alpha: 0.5) : AppColors.border),
          ),
          child: Row(
            children: [
              // Lencana ketinggian.
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: warnaKetinggian(g.ketinggian),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Symbols.landscape, color: AppColors.white, size: 18, fill: 1),
                    Text(
                      g.ketinggian <= 0 ? '—' : '$ribu.$sisa',
                      style: AppTypography.labelMd.copyWith(
                        color: AppColors.white,
                        fontSize: 13,
                        letterSpacing: 0,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      'mdpl',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.nama, style: AppTypography.titleMd.copyWith(fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(_lokasi(g), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.bodySm),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (g.adaDataJalur)
                          StatusChip(
                            label: '${g.jumlahJalur} jalur lengkap',
                            tone: ChipTone.success,
                            icon: Symbols.route,
                          )
                        else
                          const StatusChip(label: 'Peta dasar', icon: Symbols.map),
                        if (g.siapOffline)
                          const StatusChip(label: 'Offline', tone: ChipTone.info, icon: Symbols.offline_pin),
                      ],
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

/// Tombol unduh kecil di kanan baris: unduh / progres / sudah tersimpan.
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
          padding: const EdgeInsets.all(13),
          child: CircularProgressIndicator(
            value: g.progres > 0 ? g.progres : null,
            strokeWidth: 3,
            semanticsLabel: 'Mengunduh paket peta ${g.nama}',
          ),
        ),
      );
    }
    if (g.siapOffline) {
      return const SizedBox(
        width: AppSpacing.touch,
        height: AppSpacing.touch,
        child: Icon(Symbols.check_circle, color: AppColors.green, fill: 1, semanticLabel: 'Peta tersimpan offline'),
      );
    }
    return IconButton(
      tooltip: 'Unduh peta ${g.nama} (± ${g.ukuranPaketMb} MB)',
      onPressed: () => unduhPaket(context, ref, g.id),
      icon: const Icon(Symbols.download, color: AppColors.navy),
      style: IconButton.styleFrom(backgroundColor: AppColors.card, fixedSize: const Size(44, 44)),
    );
  }
}

/// Kartu besar untuk gunung dengan data jalur lengkap (navigasi pos & peringatan aktif).
class KartuJalurLengkap extends StatelessWidget {
  const KartuJalurLengkap({super.key, required this.gunung, required this.onTap});

  final Gunung gunung;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = gunung;
    return Material(
      color: AppColors.navy,
      borderRadius: AppRadius.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 210,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (g.gambar != null) Image.asset(g.gambar!, fit: BoxFit.cover, alignment: const Alignment(0, 0.6)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x220A1A2E), Color(0xE60A1A2E)],
                    stops: [0.2, 1],
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Row(
                  children: [
                    const StatusChip(label: 'Jalur lengkap', tone: ChipTone.success, dot: true, onDark: true),
                    const Spacer(),
                    if (g.siapOffline)
                      const StatusChip(
                        label: 'Siap offline',
                        tone: ChipTone.info,
                        onDark: true,
                        icon: Symbols.offline_pin,
                      ),
                  ],
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _lokasi(g).toUpperCase(),
                      style: AppTypography.labelSm.copyWith(color: AppColors.white.withValues(alpha: 0.85)),
                    ),
                    Text(g.nama, style: AppTypography.headlineMd.copyWith(color: AppColors.white)),
                    const SizedBox(height: 6),
                    Text(
                      '${Fmt.mdpl(g.ketinggian)} · ${g.jumlahJalur} jalur terpetakan · navigasi pos & peringatan aktif',
                      style: AppTypography.bodySm.copyWith(color: AppColors.white.withValues(alpha: 0.9)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Judul kelompok pulau di daftar.
class JudulPulau extends StatelessWidget {
  const JudulPulau({super.key, required this.pulau, required this.jumlah});

  final String pulau;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(color: AppColors.orange, borderRadius: AppRadius.pill),
          ),
          const SizedBox(width: 8),
          Text(pulau, style: AppTypography.headlineSm),
          const SizedBox(width: 8),
          Text('$jumlah gunung', style: AppTypography.bodySm),
        ],
      ),
    );
  }
}
