import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/cards.dart';
import '../../../core/widgets/chips.dart';
import '../../../data/models/gunung.dart';
import '../../../data/providers.dart';

/// Kartu besar bergambar untuk gunung pertama yang sudah diunduh.
class GunungUnggulanCard extends StatelessWidget {
  const GunungUnggulanCard({super.key, required this.gunung, required this.onTap});

  final Gunung gunung;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard.white(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        children: [
          SizedBox(
            height: 190,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _GambarGunung(gunung: gunung),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xCC0A1A2E)],
                      stops: [0.35, 1],
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: StatusChip(
                    label: 'Siap offline (${gunung.ukuranPaketMb} MB)',
                    tone: ChipTone.success,
                    dot: true,
                    onDark: true,
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(gunung.provinsi.toUpperCase(), style: AppTypography.labelMd.c(AppColors.white)),
                      const SizedBox(height: 2),
                      Text(gunung.nama, style: AppTypography.headlineSm.copyWith(fontSize: 20, color: AppColors.white)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Flexible(
                  child: _StatPill(icon: Symbols.altitude, teks: Fmt.mdpl(gunung.ketinggian)),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: _StatPill(
                    icon: Symbols.route,
                    teks: gunung.adaDataJalur ? '${gunung.jumlahJalur} Rute' : 'Peta dasar',
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      child: Row(
                        children: [
                          Text(
                            'Buka Detail',
                            style: AppTypography.labelMd.copyWith(fontSize: 14, color: AppColors.white),
                          ),
                          const SizedBox(width: 10),
                          const Icon(Symbols.arrow_forward, color: AppColors.white, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.icon, required this.teks});

  final IconData icon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppColors.navy),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              teks,
              style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.ink, letterSpacing: 0),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu ringkas dengan thumbnail untuk gunung lain yang sudah diunduh.
class GunungRingkasCard extends StatelessWidget {
  const GunungRingkasCard({super.key, required this.gunung, required this.onTap});

  final Gunung gunung;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard.white(
      onTap: onTap,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: SizedBox(width: 72, height: 72, child: _GambarGunung(gunung: gunung)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(gunung.nama, style: AppTypography.headlineSm),
                const SizedBox(height: 2),
                Text(
                  '${Fmt.mdpl(gunung.ketinggian)} · ${gunung.wilayah}, ${gunung.provinsi}',
                  style: AppTypography.bodyMd,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Siap offline (${gunung.ukuranPaketMb} MB)',
                        style: AppTypography.labelMd.copyWith(color: AppColors.green, letterSpacing: 0),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: const Icon(Symbols.chevron_right, color: AppColors.navy),
          ),
        ],
      ),
    );
  }
}

/// Kartu gunung yang belum diunduh / sedang diunduh.
class GunungUnduhCard extends ConsumerWidget {
  const GunungUnduhCard({super.key, required this.gunung, required this.onTap});

  final Gunung gunung;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final proses = gunung.status == StatusPaket.mengunduh || gunung.status == StatusPaket.dijeda;
    final jeda = gunung.status == StatusPaket.dijeda;

    final card = AppCard.white(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(gunung.nama, style: AppTypography.headlineSm),
                        if (proses) StatusChip(label: jeda ? 'Dijeda' : 'Proses', tone: ChipTone.warning),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${Fmt.mdpl(gunung.ketinggian)} · ${gunung.provinsi}', style: AppTypography.bodyMd),
                    if (!proses) ...[
                      const SizedBox(height: 6),
                      gunung.adaDataJalur
                          ? StatusChip(label: '${gunung.jumlahJalur} jalur terpetakan', tone: ChipTone.success)
                          : const StatusChip(label: 'Jalur belum dipetakan', tone: ChipTone.warning),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (proses)
                SizedBox(
                  width: AppSpacing.touch,
                  height: AppSpacing.touch,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: CircularProgressIndicator(
                      value: gunung.progres > 0 ? gunung.progres : null,
                      strokeWidth: 3,
                      semanticsLabel: 'Mengunduh paket peta',
                    ),
                  ),
                )
              else
                SoftButton(
                  label: 'Unduh (± ${gunung.ukuranPaketMb} MB)',
                  icon: Symbols.download,
                  onPressed: () => unduhPaket(context, ref, gunung.id),
                ),
            ],
          ),
          if (proses) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(jeda ? Symbols.pause : Symbols.sync, size: 16, color: AppColors.orangeInk),
                const SizedBox(width: 6),
                Text(
                  '${jeda ? 'Dijeda' : 'Mengunduh'} ${(gunung.progres * 100).round()}%',
                  style: AppTypography.labelMd.copyWith(color: AppColors.orangeInk, letterSpacing: 0),
                ),
                const Spacer(),
                Text(
                  '${(gunung.progres * 100).round()}%',
                  style: AppTypography.bodySm.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: AppRadius.pill,
              child: LinearProgressIndicator(value: gunung.progres, minHeight: 8),
            ),
          ],
        ],
      ),
    );

    if (!proses) return card;
    // Garis aksen oranye di sisi kiri saat proses unduh.
    return Stack(
      children: [
        card,
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          child: Container(
            width: 4,
            decoration: const BoxDecoration(
              color: AppColors.orange,
              borderRadius: BorderRadius.horizontal(left: Radius.circular(AppRadius.lg)),
            ),
          ),
        ),
      ],
    );
  }
}

class _GambarGunung extends StatelessWidget {
  const _GambarGunung({required this.gunung});

  final Gunung gunung;

  @override
  Widget build(BuildContext context) {
    if (gunung.gambar == null) {
      return const DecoratedBox(
        decoration: BoxDecoration(gradient: LinearGradient(colors: [AppColors.navy, AppColors.navyMuted])),
        child: Icon(Symbols.landscape, color: AppColors.white, size: 40),
      );
    }
    return Image.asset(gunung.gambar!, fit: BoxFit.cover, semanticLabel: gunung.nama);
  }
}

/// Mengunduh paket peta dan menampilkan hasilnya.
Future<void> unduhPaket(BuildContext context, WidgetRef ref, String gunungId) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('Mengunduh paket peta… Biarkan aplikasi terbuka.')));
  final galat = await ref.read(daftarGunungProvider.notifier).unduh(gunungId);
  messenger.showSnackBar(SnackBar(content: Text(galat ?? 'Paket peta tersimpan. Siap dipakai tanpa sinyal.')));
}
