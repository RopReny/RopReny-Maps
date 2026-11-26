import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_bars.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/cards.dart';
import '../../../core/widgets/chips.dart';
import '../../../data/models/gunung.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../../cuaca/cuaca_service.dart';
import '../../jalur/bagikan_teks.dart';
import '../widgets/gunung_cards.dart';

/// Layar 05 — Detail Gunung.
class DetailGunungScreen extends ConsumerWidget {
  const DetailGunungScreen({super.key, required this.gunungId});

  final String gunungId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gunung = ref.watch(gunungProvider(gunungId));
    if (gunung == null) {
      return const Scaffold(
        appBar: DetailAppBar(title: 'Detail Gunung'),
        body: Center(child: Text('Gunung tidak ditemukan.')),
      );
    }
    final jalur = ref.watch(jalurGunungProvider(gunungId));

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: DetailAppBar(
        title: 'Detail Gunung',
        onShare: () => bagikanTeks(teksGunung(gunung, jalur), judul: gunung.nama),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Symbols.landscape, size: 16, color: AppColors.inkVariant),
                    const SizedBox(width: 6),
                    Text('${gunung.provinsi} · RopReny Maps', style: AppTypography.labelMd.copyWith(letterSpacing: 0)),
                  ],
                ),
                const SizedBox(height: 2),
                Text('Informasi lengkap rute dan paket peta ${gunung.nama}', style: AppTypography.bodyMd),
              ],
            ),
          ),
          _Hero(gunung: gunung),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, 0),
            child: _PaketPetaSection(gunung: gunung),
          ),
          const SizedBox(height: AppSpacing.lg + 4),
          Padding(
            padding: AppSpacing.pagePadding,
            child: SectionHeader(
              title: 'Pilihan Jalur Pendakian',
              subtitle: jalur.isEmpty
                  ? 'Belum ada jalur yang dipetakan'
                  : 'Pilih jalur yang akan kamu lalui untuk memulai navigasi',
              trailing: const Icon(Symbols.hiking, color: AppColors.navy),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (jalur.isEmpty)
            const Padding(
              padding: AppSpacing.pagePadding,
              child: InfoBanner(
                judul: 'Jalur gunung ini belum dipetakan',
                isi:
                    'Peta dasar OpenStreetMap tetap bisa diunduh untuk dipakai offline, tetapi daftar pos, '
                    'navigasi menuju pos, peringatan keluar jalur, dan prakiraan cuaca per zona belum tersedia. '
                    'Kamu bisa mengimpor GPX jalur di tab Jalur setelah data tersedia.',
              ),
            ),
          for (final j in jalur)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
              child: _JalurCard(jalur: j, onTap: () => context.push(Routes.detailJalur(gunungId, j.id))),
            ),
          if (jalur.length > 1) ...[
            const SizedBox(height: AppSpacing.sm),
            Padding(
              padding: AppSpacing.pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PERENCANAAN LANJUTAN', style: AppTypography.labelMd.c(AppColors.inkVariant)),
                  const SizedBox(height: 12),
                  OutlineRowButton(
                    label: 'Bandingkan ${jalur.length} Jalur Sekaligus',
                    icon: Symbols.compare_arrows,
                    onPressed: () => context.push(Routes.bandingkanJalur(gunungId)),
                  ),
                  const SizedBox(height: 10),
                  OutlineRowButton(
                    label: 'Rencanakan Lintas Jalur (Naik–Turun)',
                    icon: Symbols.alt_route,
                    iconColor: AppColors.orange,
                    onPressed: () => context.push(Routes.rencanaPendakian(gunungId)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Hero extends ConsumerWidget {
  const _Hero({required this.gunung});

  final Gunung gunung;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cuaca = gunung.adaDataJalur ? ref.watch(cuacaProvider(gunung.id)).value : null;
    final kondisi = cuaca == null ? null : kondisiWmo(cuaca.puncak.kode);
    return SizedBox(
      height: 260,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (gunung.id == 'bawakaraeng')
            Image.asset('assets/images/bawakaraeng_hero.jpg', fit: BoxFit.cover)
          else if (gunung.gambar != null)
            Image.asset(gunung.gambar!, fit: BoxFit.cover)
          else
            const ColoredBox(color: AppColors.navy),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x330A1A2E), Color(0x000A1A2E), Color(0xE60A1A2E)],
                stops: [0, 0.35, 1],
              ),
            ),
          ),
          Positioned(
            top: 14,
            left: AppSpacing.page,
            right: AppSpacing.page,
            child: Row(
              children: [
                const Spacer(),
                if (cuaca != null && kondisi != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: const BoxDecoration(color: AppColors.navy, borderRadius: AppRadius.pill),
                    child: Row(
                      children: [
                        Icon(kondisi.ikon, size: 16, color: AppColors.white),
                        const SizedBox(width: 6),
                        Text(
                          'Puncak ${cuaca.puncak.suhu.round()}°C · ${kondisi.label}',
                          style: AppTypography.labelMd.copyWith(
                            fontSize: 12,
                            color: AppColors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            left: AppSpacing.page,
            right: AppSpacing.page,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Symbols.location_on, size: 16, color: AppColors.white),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${gunung.wilayah}, ${gunung.provinsi}'.toUpperCase(),
                        style: AppTypography.labelMd.c(AppColors.white.withValues(alpha: 0.9)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(gunung.nama, style: AppTypography.headlineLg.copyWith(fontSize: 28, color: AppColors.white)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Symbols.altitude, size: 18, color: AppColors.white),
                    const SizedBox(width: 6),
                    Text(
                      Fmt.mdpl(gunung.ketinggian),
                      style: AppTypography.labelMd.copyWith(fontSize: 14, color: AppColors.white, letterSpacing: 0),
                    ),
                    if (gunung.kesulitan != null) ...[
                      Text('   •   ', style: AppTypography.bodySm.c(AppColors.white)),
                      Flexible(
                        child: Text(
                          'Tingkat Kesulitan: ${gunung.kesulitan}',
                          style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.white, letterSpacing: 0),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaketPetaSection extends ConsumerStatefulWidget {
  const _PaketPetaSection({required this.gunung});

  final Gunung gunung;

  @override
  ConsumerState<_PaketPetaSection> createState() => _PaketPetaSectionState();
}

class _PaketPetaSectionState extends ConsumerState<_PaketPetaSection> {
  bool _memperbarui = false;

  /// Memperbarui = hapus lalu unduh ulang agar tile terbaru dari OpenStreetMap.
  Future<void> _perbarui() async {
    setState(() => _memperbarui = true);
    await ref.read(daftarGunungProvider.notifier).hapus(widget.gunung.id);
    if (!mounted) return;
    await unduhPaket(context, ref, widget.gunung.id);
    if (mounted) setState(() => _memperbarui = false);
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.gunung;
    final siap = g.siapOffline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Paket Peta Offline',
          trailing: StatusChip(
            label: siap ? 'Tersimpan' : 'Belum diunduh',
            tone: siap ? ChipTone.success : ChipTone.neutral,
          ),
        ),
        const SizedBox(height: 12),
        _PaketCard(
          icon: Symbols.layers,
          iconColor: AppColors.navy,
          judul: 'Peta Standar OpenStreetMap',
          terverifikasi: siap,
          deskripsi: 'Vektor zoom 9–14 · ± ${g.ukuranPaketMb} MB · area ± 14 × 14 km',
          catatan: siap ? 'Tersimpan di perangkat' : 'Unduh selagi ada internet',
          aksi: siap
              ? SoftButton(
                  label: _memperbarui ? 'Memeriksa...' : 'Perbarui Peta',
                  icon: Symbols.sync,
                  onPressed: _memperbarui ? null : _perbarui,
                )
              : SoftButton(
                  label: g.status == StatusPaket.tersedia
                      ? 'Unduh (± ${g.ukuranPaketMb} MB)'
                      : 'Mengunduh ${(g.progres * 100).round()}%',
                  icon: Symbols.download,
                  onPressed: g.status == StatusPaket.tersedia ? () => unduhPaket(context, ref, g.id) : null,
                ),
        ),
        const SizedBox(height: 12),
        _PaketCard(
          icon: Symbols.satellite_alt,
          iconColor: AppColors.orange,
          judul: 'Peta Satelit Resolusi Tinggi',
          deskripsi: 'Butuh sumber citra berlisensi untuk offline',
          catatan: 'Fase lanjutan',
          aksi: const SoftButton(label: 'Segera Hadir', icon: Symbols.schedule, onPressed: null),
        ),
      ],
    );
  }
}

class _PaketCard extends StatelessWidget {
  const _PaketCard({
    required this.icon,
    required this.iconColor,
    required this.judul,
    required this.deskripsi,
    required this.catatan,
    required this.aksi,
    this.terverifikasi = false,
  });

  final IconData icon;
  final Color iconColor;
  final String judul;
  final String deskripsi;
  final String catatan;
  final Widget aksi;
  final bool terverifikasi;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(icon, color: iconColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text(judul, style: AppTypography.titleMd)),
                        if (terverifikasi) ...[
                          const SizedBox(width: 6),
                          const Icon(Symbols.check_circle, size: 18, color: AppColors.green),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(deskripsi, style: AppTypography.bodyMd),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: Text(catatan, style: AppTypography.bodySm)),
              const SizedBox(width: 10),
              aksi,
            ],
          ),
        ],
      ),
    );
  }
}

class _JalurCard extends StatelessWidget {
  const _JalurCard({required this.jalur, required this.onTap});

  final Jalur jalur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final warna = AppColors.trail(jalur.kode);
    final (tagTone, ikonKanan) = switch (jalur.kode) {
      'A' => (ChipTone.warning, Symbols.star),
      'B' => (ChipTone.neutral, Symbols.landscape),
      _ => (ChipTone.danger, Symbols.warning),
    };
    return DecoratedBox(
      decoration: const BoxDecoration(borderRadius: AppRadius.card, boxShadow: AppColors.softShadow),
      child: Material(
        color: AppColors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 6, color: warna),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  TrailBadge(kode: jalur.kode, label: jalur.namaLengkap),
                                  StatusChip(label: jalur.label, tone: tagTone),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(ikonKanan, color: warna, size: 22),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(jalur.deskripsi, style: AppTypography.bodyMd.copyWith(height: 1.45)),
                        const SizedBox(height: 12),
                        TwoColumnGrid(
                          children: [
                            MetricTile(
                              icon: Symbols.straighten,
                              iconColor: warna,
                              label: 'Jarak',
                              value: Fmt.km(jalur.jarakKm),
                              color: AppColors.card,
                            ),
                            MetricTile(
                              icon: Symbols.trending_up,
                              iconColor: warna,
                              label: 'Elevasi',
                              value: Fmt.naik(jalur.elevasiNaik),
                              color: AppColors.card,
                            ),
                            MetricTile(
                              icon: Symbols.schedule,
                              iconColor: warna,
                              label: 'Waktu',
                              value: '${jalur.waktu} Jam',
                              color: AppColors.card,
                            ),
                            _MataAirTile(teks: jalur.mataAir, warna: warna),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SoftButton(
                          label: 'Lihat & Pilih Jalur ${jalur.nama}',
                          trailingIcon: Symbols.arrow_forward,
                          expand: true,
                          onPressed: onTap,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MataAirTile extends StatelessWidget {
  const _MataAirTile({required this.teks, required this.warna});

  final String teks;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(Symbols.water_drop, size: 18, color: warna),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mata Air', style: AppTypography.bodySm.c(AppColors.telemetryGray)),
                Text(teks, style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.ink, letterSpacing: 0)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
