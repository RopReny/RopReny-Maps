import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../../core/router/routes.dart';
import '../../../core/sensors/sensor_services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/chips.dart';
import '../../../data/models/gunung.dart';
import '../../../data/providers.dart';
import '../../gunung/widgets/gunung_cards.dart';
import '../../cuaca/cuaca_service.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/rekaman_notifier.dart';
import '../../navigasi/sensor_providers.dart';

// Panel informasi di atas & bawah peta navigasi (layar 09).
class BannerIzinLokasi extends ConsumerWidget {
  const BannerIzinLokasi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final izin = ref.watch(izinLokasiProvider).value;
    if (izin == null || izin == StatusIzinLokasi.diizinkan) return const SizedBox.shrink();
    final (teks, tombol) = switch (izin) {
      StatusIzinLokasi.layananMati => ('GPS ponsel mati. Aktifkan Lokasi untuk navigasi.', 'Periksa Lagi'),
      StatusIzinLokasi.ditolakPermanen => (
        'Izin lokasi ditolak. Buka pengaturan aplikasi untuk mengizinkan.',
        'Pengaturan',
      ),
      _ => ('Izinkan lokasi agar posisimu tampil di peta, tanpa sinyal seluler.', 'Izinkan'),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
        decoration: BoxDecoration(color: AppColors.redSoft, borderRadius: BorderRadius.circular(AppRadius.md)),
        child: Row(
          children: [
            const Icon(Symbols.location_off, color: AppColors.red),
            const SizedBox(width: 10),
            Expanded(child: Text(teks, style: AppTypography.bodySm.c(AppColors.ink))),
            TextButton(
              onPressed: () async {
                final n = ref.read(izinLokasiProvider.notifier);
                if (izin == StatusIzinLokasi.ditolakPermanen) {
                  await ref.read(lokasiServiceProvider).bukaPengaturan();
                } else if (izin == StatusIzinLokasi.layananMati) {
                  await n.periksaUlang();
                } else {
                  await n.minta();
                }
              },
              child: Text(tombol, style: AppTypography.labelMd.c(AppColors.red)),
            ),
          ],
        ),
      ),
    );
  }
}

class BannerJalurPerkiraan extends ConsumerWidget {
  const BannerJalurPerkiraan({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jalur = ref.watch(jalurAktifProvider);
    if (jalur == null || jalur.terverifikasi) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 0),
      child: Material(
        color: AppColors.orangeSoft.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => context.go(Routes.jalur),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Symbols.info, color: AppColors.orangeInk, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Garis ${jalur.jalur.namaLengkap} masih perkiraan. Peringatan keluar jalur nonaktif — '
                    'impor GPX hasil survei di tab Jalur.',
                    style: AppTypography.bodySm.c(AppColors.ink),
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

/// Gunung di peta belum punya paket peta offline: tanpa sinyal petanya akan kosong.
/// Wajib unduh peta Standar (peta lama sudah dihapus); tombolnya langsung mengunduh di sini.
class BannerPetaOffline extends ConsumerWidget {
  const BannerPetaOffline({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(petaOfflineServiceProvider).didukung) return const SizedBox.shrink();
    final id = ref.watch(gunungDiPetaProvider) ?? gunungAktifDefault;
    final g = ref.watch(gunungProvider(id));
    if (g == null || g.siapOffline) return const SizedBox.shrink();
    final mengunduh = g.status == StatusPaket.mengunduh;
    return Material(
      elevation: 3,
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        decoration: BoxDecoration(
          color: AppColors.redSoft.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.red.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            const Icon(Symbols.cloud_off, color: AppColors.red, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                mengunduh
                    ? 'Mengunduh peta offline ${g.nama}… ${(g.progres * 100).round()}%'
                    : 'Peta offline ${g.nama} belum diunduh. Tanpa sinyal, peta akan kosong.',
                style: AppTypography.bodySm.c(AppColors.ink),
              ),
            ),
            const SizedBox(width: 6),
            if (mengunduh)
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, value: g.progres > 0 ? g.progres : null),
              )
            else
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 14)),
                onPressed: () => unduhPaket(context, ref, id),
                child: Text('Unduh ${g.ukuranPaketMb} MB'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Gunung dipilih tanpa jalur aktif: jelaskan, beri jalan pintas memilih jalur / kembali ke rencana.
class BannerGunungTanpaJalur extends ConsumerWidget {
  const BannerGunungTanpaJalur({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(gunungPetaProvider);
    if (id == null) return const SizedBox.shrink();
    final gunung = ref.watch(gunungProvider(id));
    final merekam = ref.watch(rekamanProvider).aktif;
    final rencana = ref.watch(rencanaProvider);
    final jalurRencana = rencana == null ? null : ref.watch(jalurProvider(rencana.naikId));
    final adaJalur = gunung?.adaDataJalur ?? false;
    final nama = gunung?.nama ?? 'gunung ini';
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 0),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(adaJalur ? Symbols.alt_route : Symbols.edit_road, color: AppColors.navy, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      merekam
                          ? 'Merekam jalur baru di $nama. Tandai pos & mata air saat lewat, lalu jadikan jalur '
                                'dari Detail Gunung.'
                          : adaJalur
                          ? '$nama dipilih, tetapi jalurnya belum. Pilih jalur agar navigasi pos & peringatan '
                                'keluar jalur aktif.'
                          : '$nama belum punya jalur. Pakai jalur otomatis dari OpenStreetMap, tambah jalur '
                                'sendiri, atau tekan Mulai Rekam untuk merekamnya.',
                      style: AppTypography.bodySm.c(AppColors.ink),
                    ),
                  ),
                ],
              ),
              if (!merekam)
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 4,
                  children: [
                    if (jalurRencana != null)
                      TextButton(
                        onPressed: () => ref.read(gunungPetaProvider.notifier).hapus(),
                        child: Text('Kembali ke ${jalurRencana.namaLengkap}'),
                      ),
                    TextButton(
                      onPressed: () => context.push(Routes.detailGunung(id)),
                      child: Text(adaJalur ? 'Pilih Jalur' : 'Lihat Pilihan Jalur'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SimulasiChip extends StatelessWidget {
  const SimulasiChip({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.orangeSoft.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                const Icon(Symbols.fork_right, color: AppColors.orangeInk, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Simulasi: Lihat Peringatan Percabangan',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.ink, letterSpacing: 0),
                  ),
                ),
                Text('UJI COBA', style: AppTypography.labelMd.copyWith(color: AppColors.orangeInk)),
                const Icon(Symbols.chevron_right, color: AppColors.orangeInk, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class InfoNavigasiBar extends ConsumerWidget {
  const InfoNavigasiBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diPeta = ref.watch(gunungDiPetaProvider);
    final gunungId = diPeta ?? gunungAktifDefault;
    final gunung = diPeta == null ? null : ref.watch(gunungProvider(gunungId));
    final jalur = ref.watch(jalurAktifProvider);
    final posisi = ref.watch(posisiProvider).value;
    final cuaca = ref.watch(cuacaProvider(gunungId)).value;

    final akurasi = posisi?.akurasi;
    final (warnaGps, teksGps) = akurasi == null
        ? (AppColors.telemetryGray, 'Mencari sinyal GPS…')
        : akurasi <= 10
        ? (AppColors.green, 'GPS Akurat ±${Fmt.desimal(akurasi)} m')
        : akurasi <= 30
        ? (AppColors.orangeInk, 'GPS Sedang ±${akurasi.round()} m')
        : (AppColors.red, 'GPS Lemah ±${akurasi.round()} m');

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.softShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          gunung == null ? 'Belum memilih jalur' : gunung.nama.replaceFirst('Gunung', 'Gn.'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMd.copyWith(fontSize: 15),
                        ),
                      ),
                      if (jalur != null) ...[
                        const SizedBox(width: 6),
                        TrailBadge(kode: jalur.jalur.kode, compact: true),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(color: warnaGps, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          teksGps,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelMd.copyWith(color: warnaGps, letterSpacing: 0),
                        ),
                      ),
                      if (jalur != null)
                        Flexible(
                          child: Text(
                            ' • ${jalur.turun ? 'Turun' : 'Naik'} ${jalur.jalur.nama}',
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodySm,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: AppColors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: const BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () => context.go(Routes.cuaca),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Icon(
                      cuaca == null ? Symbols.partly_cloudy_day : kondisiWmo(cuaca.puncak.kode).ikon,
                      color: AppColors.orange,
                      size: 26,
                    ),
                    const SizedBox(width: 6),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cuaca == null ? '--°C' : '${cuaca.puncak.suhu.round()}°C',
                          style: AppTypography.telemetrySm,
                        ),
                        Text(
                          cuaca == null ? 'Cuaca' : kondisiWmo(cuaca.puncak.kode).label,
                          style: AppTypography.bodySm.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ModeRotasiChip extends StatelessWidget {
  const ModeRotasiChip({super.key, required this.ikutiArah});

  final bool ikutiArah;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppRadius.base),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikutiArah ? Symbols.navigation : Symbols.explore, size: 16, color: AppColors.ink),
          const SizedBox(width: 6),
          Text(
            ikutiArah ? 'Ikuti arah hadap' : 'Utara di atas',
            style: AppTypography.bodySm.copyWith(color: AppColors.ink),
          ),
        ],
      ),
    );
  }
}

class TelemetriStrip extends ConsumerWidget {
  const TelemetriStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rekaman = ref.watch(rekamanProvider);
    final elev = ref.watch(ketinggianProvider).meter;
    final posisi = ref.watch(posisiProvider).value;

    Widget kolom(String label, Widget nilai) => Expanded(
      child: Column(
        children: [
          Text(label.toUpperCase(), style: AppTypography.labelSm.c(AppColors.inkVariant)),
          const SizedBox(height: 4),
          FittedBox(child: nilai),
        ],
      ),
    );
    Widget angka(String v, String? unit) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: v, style: AppTypography.telemetryMd.copyWith(fontSize: 22)),
          if (unit != null) TextSpan(text: ' $unit', style: AppTypography.bodySm),
        ],
      ),
      maxLines: 1,
    );
    const pemisah = VerticalDivider(width: 1, indent: 4, endIndent: 4);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            kolom('Elevasi', angka(elev == null ? '--' : Fmt.ribuan(elev.round()), 'm')),
            pemisah,
            kolom('Jarak', angka(Fmt.desimal(rekaman.jarakM / 1000), 'km')),
            pemisah,
            kolom('Durasi', angka(formatDurasi(rekaman.durasi), null)),
            pemisah,
            kolom('Kecepatan', angka(Fmt.desimal((posisi?.kecepatan ?? 0) * 3.6), 'km/j')),
          ],
        ),
      ),
    );
  }
}
