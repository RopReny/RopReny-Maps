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
import '../../../core/widgets/daftar_grup.dart';
import '../../../data/models/gunung.dart';
import '../../../data/providers.dart';
import '../../gunung/widgets/gunung_cards.dart';
import '../../cuaca/cuaca_service.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/rekaman_notifier.dart';
import '../../navigasi/sensor_providers.dart';
import '../map/satelit_offline.dart';
import '../peta_state.dart';

/// Panel informasi di atas & bawah peta navigasi (layar 09).

/// Banner tipis seragam: ikon kecil berwarna, teks, dan aksi opsional di kanan. Latar putih bergaris.
class _Banner extends StatelessWidget {
  const _Banner({required this.ikon, required this.warna, required this.teks, this.aksi, this.onTap, this.bawah});

  final IconData ikon;
  final Color warna;
  final String teks;
  final Widget? aksi;
  final VoidCallback? onTap;
  final Widget? bawah;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 0),
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, 8, aksi == null && onTap == null ? 12 : 4, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(ikon, color: warna, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(teks, style: AppTypography.bodyMd.c(AppColors.ink))),
                      ?aksi,
                      if (aksi == null && onTap != null)
                        const Icon(Symbols.chevron_right, color: AppColors.outline, size: 20),
                    ],
                  ),
                  ?bawah,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
    return _Banner(
      ikon: Symbols.location_off,
      warna: AppColors.red,
      teks: teks,
      aksi: TextButton(
        style: TextButton.styleFrom(foregroundColor: AppColors.red),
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
        child: Text(tombol),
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
    return _Banner(
      ikon: Symbols.info,
      warna: AppColors.orangeInk,
      teks:
          'Garis ${jalur.jalur.namaLengkap} masih perkiraan, peringatan keluar jalur nonaktif. '
          'Impor GPX di tab Jalur.',
      onTap: () => context.go(Routes.jalur),
    );
  }
}

/// Gunung di peta belum punya paket peta offline: tanpa sinyal petanya akan kosong.
/// Wajib unduh peta Standar (peta lama sudah dihapus); tombolnya langsung mengunduh di sini.
class BannerPetaOffline extends ConsumerWidget {
  const BannerPetaOffline({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final satelit = ref.watch(lapisanPetaProvider.select((p) => p.jenis.pakaiSatelit));
    final didukung = satelit
        ? ref.watch(satelitOfflineServiceProvider).didukung
        : ref.watch(petaOfflineServiceProvider).didukung;
    if (!didukung) return const SizedBox.shrink();
    final id = ref.watch(gunungDiPetaProvider) ?? gunungAktifDefault;
    final g = ref.watch(gunungProvider(id));
    final paket = satelit ? ref.watch(paketSatelitProvider)[id] : null;
    if (g == null || (satelit ? paket?.siap == true : g.siapOffline)) return const SizedBox.shrink();
    final mengunduh = satelit ? paket?.mengunduh == true : g.status == StatusPaket.mengunduh;
    final progres = satelit ? paket?.progres ?? 0.0 : g.progres;
    final nama = satelit ? 'satelit & 3D' : 'offline';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          const Icon(Symbols.cloud_off, color: AppColors.red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              mengunduh
                  ? 'Mengunduh peta $nama ${g.nama}… ${(progres * 100).round()}%'
                  : 'Peta $nama ${g.nama} belum diunduh. Tanpa sinyal, peta akan kosong.',
              style: AppTypography.bodySm.c(AppColors.ink),
            ),
          ),
          const SizedBox(width: 6),
          if (mengunduh) ...[
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5, value: progres > 0 ? progres : null),
            ),
            IconButton(
              tooltip: 'Batalkan unduhan',
              icon: const Icon(Symbols.close, size: 20),
              onPressed: () => satelit
                  ? ref.read(paketSatelitProvider.notifier).batalkan(id)
                  : ref.read(daftarGunungProvider.notifier).batalkan(id),
            ),
          ] else
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                textStyle: AppTypography.bodyMd.w(600),
              ),
              onPressed: () => satelit ? unduhSatelit(context, ref, g) : unduhPaket(context, ref, id),
              child: Text('Unduh ${satelit ? perkiraanSatelitMb : g.ukuranPaketMb} MB'),
            ),
        ],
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
    return _Banner(
      ikon: adaJalur ? Symbols.alt_route : Symbols.edit_road,
      warna: AppColors.navy,
      teks: merekam
          ? 'Merekam jalur baru di $nama. Tandai pos & mata air saat lewat, lalu jadikan jalur dari Detail Gunung.'
          : adaJalur
          ? '$nama dipilih, tetapi jalurnya belum. Pilih jalur agar navigasi pos & peringatan keluar jalur aktif.'
          : '$nama belum punya jalur. Pakai jalur otomatis dari OpenStreetMap, tambah jalur sendiri, atau '
                'tekan Mulai Rekam untuk merekamnya.',
      bawah: merekam
          ? null
          : Wrap(
              alignment: WrapAlignment.end,
              spacing: 4,
              children: [
                if (jalurRencana != null)
                  TextButton(
                    onPressed: () => ref.read(gunungPetaProvider.notifier).hapus(),
                    child: Text('Kembali ke ${jalurRencana.namaLengkap}'),
                  ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.navy),
                  onPressed: () => context.push(Routes.detailGunung(id)),
                  child: Text(adaJalur ? 'Pilih Jalur' : 'Lihat Pilihan Jalur'),
                ),
              ],
            ),
    );
  }
}

/// Pintasan simulasi peringatan (hanya build debug).
class SimulasiChip extends StatelessWidget {
  const SimulasiChip({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Banner(
      ikon: Symbols.science,
      warna: AppColors.telemetryGray,
      teks: 'Simulasi: Lihat Peringatan Percabangan',
      onTap: onTap,
    );
  }
}

/// Baris status di atas peta: gunung & jalur, kualitas GPS, dan cuaca puncak (tanpa kartu).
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

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (jalur != null) ...[TrailDot(kode: jalur.jalur.kode, size: 20), const SizedBox(width: 8)],
                  Flexible(
                    child: Text(
                      gunung == null ? 'Belum memilih jalur' : gunung.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyLg.w(600).c(AppColors.ink),
                    ),
                  ),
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
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      teksGps,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.w(500).c(warnaGps),
                    ),
                  ),
                  if (jalur != null)
                    Flexible(
                      child: Text(
                        ' · ${jalur.turun ? 'Turun' : 'Naik'} ${jalur.jalur.nama}',
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => context.go(Routes.cuaca),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Icon(
                    cuaca == null ? Symbols.partly_cloudy_day : kondisiWmo(cuaca.puncak.kode).ikon,
                    color: AppColors.inkVariant,
                    size: 22,
                  ),
                  const SizedBox(width: 6),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cuaca == null ? '--°C' : '${cuaca.puncak.suhu.round()}°C', style: AppTypography.telemetrySm),
                      Text(
                        cuaca == null ? 'Cuaca' : kondisiWmo(cuaca.puncak.kode).label,
                        style: AppTypography.bodySm.c(AppColors.telemetryGray),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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

/// Angka perjalanan: elevasi, jarak, durasi, kecepatan.
class TelemetriStrip extends ConsumerWidget {
  const TelemetriStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rekaman = ref.watch(rekamanProvider);
    final elev = ref.watch(ketinggianProvider).meter;
    final posisi = ref.watch(posisiProvider).value;
    return GrupDaftar(
      children: [
        DeretAngka(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 14),
          item: [
            ('Elevasi', elev == null ? '--' : Fmt.ribuan(elev.round()), 'm'),
            ('Jarak', Fmt.desimal(rekaman.jarakM / 1000), 'km'),
            ('Durasi', formatDurasi(rekaman.durasi), null),
            ('Kecepatan', Fmt.desimal((posisi?.kecepatan ?? 0) * 3.6), 'km/j'),
          ],
        ),
      ],
    );
  }
}
