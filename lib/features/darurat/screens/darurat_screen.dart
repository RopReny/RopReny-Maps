import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/tab_app_bar.dart';
import '../../../core/geo/geo.dart';
import '../../../core/geo/koordinat.dart';
import '../../profil/pengaturan_state.dart';
import '../../../data/katalog/kontak_darurat.dart';
import '../../../data/providers.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/sensor_providers.dart';
import '../sinyal_sos.dart';

/// Layar 16 — Darurat SOS: koordinat SAR, SMS lokasi, kontak evakuasi, protokol bertahan hidup.
class DaruratScreen extends ConsumerWidget {
  const DaruratScreen({super.key});

  Future<void> _buka(BuildContext context, Uri uri, String gagal) async {
    final ok = await launchUrl(uri);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(gagal)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posisi = ref.watch(posisiProvider).value;
    final elev = ref.watch(ketinggianProvider).meter ?? posisi?.elevasi;
    final gunungId = ref.watch(gunungDiPetaProvider) ?? gunungAktifDefault;
    final gunung = ref.watch(gunungProvider(gunungId));
    final namaGunung = gunung?.nama.replaceFirst('Gunung', 'Gn') ?? 'gunung';
    final pesan = posisi == null
        ? 'SOS RopReny Maps: Butuh bantuan di $namaGunung. Lokasi GPS belum terkunci.'
        : 'SOS RopReny Maps: Butuh bantuan di $namaGunung koordinat '
              '${posisi.titik.lat.toStringAsFixed(5)}, ${posisi.titik.lon.toStringAsFixed(5)} '
              '(${Geo.dmsLengkap(posisi.titik)})${elev == null ? '' : ', Elevasi ${elev.round()} mdpl'}, '
              'akurasi ±${posisi.akurasi.round()} m';
    return Scaffold(
      appBar: BackTitleAppBar(
        title: 'Darurat SOS',
        onBack: () => context.canPop() ? context.pop() : context.go(Routes.peta),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          Container(
            color: AppColors.redSoft,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    posisi == null ? 'MENUNGGU LOKASI GPS…' : 'KOORDINAT SIAP DIBAGIKAN',
                    style: AppTypography.labelMd.c(AppColors.red),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: const BoxDecoration(color: AppColors.white, borderRadius: AppRadius.pill),
                  child: Row(
                    children: [
                      const Icon(Symbols.satellite_alt, size: 14, color: AppColors.ink),
                      const SizedBox(width: 4),
                      Text(
                        posisi == null ? 'TANPA GPS' : 'GPS ±${posisi.akurasi.round()} m',
                        style: AppTypography.labelSm.c(AppColors.ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Kartu(
                  child: Text(
                    'Pusat bantuan darurat, koordinat SAR offline, dan panduan sinyal SOS. Data ini dapat disalin '
                    'atau dikirim melalui SMS seluler tanpa paket data.',
                    style: AppTypography.bodyMd,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _KartuKoordinat(
                  namaGunung: namaGunung,
                  onSalin: () async {
                    await Clipboard.setData(
                      ClipboardData(
                        text: posisi == null
                            ? 'Lokasi belum tersedia'
                            : '${Geo.dmsLengkap(posisi.titik)} (${Geo.desimal(posisi.titik)})',
                      ),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text('Koordinat disalin ke papan klip.')));
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                const _KartuAlatSinyal(),
                const SizedBox(height: AppSpacing.md),
                _Kartu(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(color: AppColors.orangeSoft, shape: BoxShape.circle),
                            child: const Icon(Symbols.sms, color: AppColors.orangeInk, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('SMS Lokasi & Sinyal Lemah', style: AppTypography.titleMd.copyWith(fontSize: 17)),
                                const SizedBox(height: 2),
                                Text(
                                  'Format ringkas ramah 1 bar. Membuka aplikasi SMS dengan teks darurat terisi otomatis.',
                                  style: AppTypography.bodySm.copyWith(fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(AppRadius.base),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('PRATINJAU PESAN TERKIRIM:', style: AppTypography.labelSm),
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              color: AppColors.white,
                              child: Text(
                                pesan,
                                style: AppTypography.bodySm.copyWith(
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                  color: AppColors.ink,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      PrimaryButton(
                        label: 'Kirim SMS Lokasi Darurat',
                        leadingIcon: Symbols.send,
                        color: AppColors.orange,
                        onPressed: () => _buka(
                          context,
                          Uri.parse('sms:?body=${Uri.encodeComponent(pesan)}'),
                          'Aplikasi SMS tidak tersedia di perangkat ini.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(child: Text('Kontak Evakuasi Cepat', style: AppTypography.headlineSm)),
                    Text('Prioritas Jalur Lembanna', style: AppTypography.bodySm),
                  ],
                ),
                const SizedBox(height: 12),
                for (final k in KontakDaruratKatalog.kontak) ...[
                  _KartuKontak(
                    kontak: k,
                    onPanggil: () => _buka(
                      context,
                      Uri(scheme: 'tel', path: k.nomor.replaceAll(RegExp(r'[^0-9+]'), '')),
                      'Panggilan tidak tersedia di perangkat ini.',
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: AppSpacing.md),
                Text('Protokol Bertahan Hidup Lapangan', style: AppTypography.headlineSm),
                const SizedBox(height: 12),
                const _Protokol(
                  ikon: Symbols.campaign,
                  judul: 'Sinyal Peluit & Senter Internasional',
                  poin: [
                    (
                      'Tiup peluit 3 kali berturut-turut',
                      ' (interval 1 detik per tiupan). Berhenti selama 1 menit penuh, kemudian ulangi. Tiga sinyal '
                          'tanda bahaya adalah standar universal Alpine SAR.',
                    ),
                    (
                      'Malam hari:',
                      ' Sorotkan senter/headlamp ke arah punggungan sebanyak 3 kilatan cepat, jeda 1 menit, ulangi. '
                          'Jangan menyinari helikopter langsung di kokpit.',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const _Protokol(
                  ikon: Symbols.medical_services,
                  judul: 'Penanganan Gejala Hipotermia',
                  poin: [
                    (
                      'Ganti pakaian basah:',
                      ' Segera isolasi tubuh dari tanah basah menggunakan matras busa & foil emergency thermal blanket.',
                    ),
                    (
                      'Hangatkan inti tubuh:',
                      ' Berikan cairan manis hangat jika penyintas sadar penuh. Letakkan botol air hangat di area '
                          'lipatan paha dan ketiak.',
                    ),
                    (
                      'Pantangan:',
                      ' Jangan menggosok ekstremitas tangan/kaki secara kasar atau memberi stimulan kafein berlebih.',
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'Kembali ke Peta Navigasi',
                  leadingIcon: Symbols.map,
                  onPressed: () => context.go(Routes.peta),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Kartu extends StatelessWidget {
  const _Kartu({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: AppRadius.card,
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );
}

/// Senter SOS & peluit SOS: sinyal darurat yang bekerja tanpa sinyal seluler.
class _KartuAlatSinyal extends ConsumerWidget {
  const _KartuAlatSinyal();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sinyalSosProvider);
    final n = ref.read(sinyalSosProvider.notifier);

    Widget tombol({
      required bool aktif,
      required IconData ikon,
      required String judul,
      required String isi,
      required VoidCallback onTap,
    }) => Expanded(
      child: Material(
        color: aktif ? AppColors.red : AppColors.redSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(ikon, color: aktif ? AppColors.white : AppColors.red, size: 30, fill: aktif ? 1 : 0),
                const SizedBox(height: 8),
                Text(
                  aktif ? 'Matikan' : judul,
                  style: AppTypography.titleMd.copyWith(color: aktif ? AppColors.white : AppColors.red),
                ),
                Text(
                  aktif ? 'Sedang aktif · pola SOS' : isi,
                  style: AppTypography.bodySm.copyWith(color: aktif ? AppColors.white : AppColors.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return _Kartu(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sinyal Tanpa Pulsa', style: AppTypography.titleMd.copyWith(fontSize: 17)),
          const SizedBox(height: 2),
          Text(
            'Pola SOS internasional (··· ––– ···) agar tim SAR yang mendekat bisa melihat & mendengarmu.',
            style: AppTypography.bodySm,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              tombol(
                aktif: s.senter,
                ikon: Symbols.flashlight_on,
                judul: 'Senter SOS',
                isi: 'Lampu kilat berkedip',
                onTap: () async {
                  HapticFeedback.mediumImpact();
                  final ok = await n.senter(!s.senter);
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text('Lampu kilat tidak tersedia di perangkat ini.')));
                  }
                },
              ),
              const SizedBox(width: 10),
              tombol(
                aktif: s.peluit,
                ikon: Symbols.campaign,
                judul: 'Peluit SOS',
                isi: 'Bunyi keras berulang',
                onTap: () {
                  HapticFeedback.mediumImpact();
                  n.peluit(!s.peluit);
                },
              ),
            ],
          ),
          if (s.peluit) ...[
            const SizedBox(height: 8),
            Text('Naikkan volume media ke maksimal.', style: AppTypography.bodySm.copyWith(color: AppColors.red)),
          ],
        ],
      ),
    );
  }
}

class _KartuKoordinat extends ConsumerWidget {
  const _KartuKoordinat({required this.onSalin, required this.namaGunung});

  final VoidCallback onSalin;
  final String namaGunung;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posisi = ref.watch(posisiProvider).value;
    final elev = ref.watch(ketinggianProvider).meter ?? posisi?.elevasi;
    Widget kotak(String label, String nilai, String unit, {Color warna = AppColors.ink}) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(AppRadius.base)),
        child: Column(
          children: [
            Text(label, style: AppTypography.bodySm),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: nilai, style: AppTypography.telemetryMd.c(warna)),
                  TextSpan(text: ' $unit', style: AppTypography.bodySm),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.red,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: AppColors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                  child: const Icon(Symbols.crisis_alert, color: AppColors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Lokasi Saya Sekarang', style: AppTypography.headlineSm.c(AppColors.white)),
                      Text(
                        namaGunung.toUpperCase(),
                        style: AppTypography.labelSm.c(AppColors.white.withValues(alpha: 0.85)),
                      ),
                    ],
                  ),
                ),
                const Icon(Symbols.location_on, color: AppColors.white),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.md)),
                  child: Column(
                    children: [
                      Text('FORMAT STANDAR SAR (DMS)', style: AppTypography.labelSm),
                      const SizedBox(height: 4),
                      FittedBox(
                        child: SelectableText(
                          posisi == null ? 'Mencari sinyal GPS…' : Geo.dmsLengkap(posisi.titik),
                          style: AppTypography.telemetryMd.copyWith(color: AppColors.ink),
                        ),
                      ),
                      const Divider(height: 20),
                      Text('DESIMAL / WGS84', style: AppTypography.labelSm),
                      const SizedBox(height: 2),
                      SelectableText(
                        posisi == null ? '--' : Geo.desimal(posisi.titik),
                        style: AppTypography.telemetrySm.copyWith(color: AppColors.ink),
                      ),
                      // Format pilihan di Pengaturan (UTM untuk peta kertas/kompas) ikut ditampilkan.
                      if (ref.watch(pengaturanProvider.select((p) => p.format)) == FormatKoordinat.utm) ...[
                        const Divider(height: 20),
                        Text('UTM', style: AppTypography.labelSm),
                        const SizedBox(height: 2),
                        SelectableText(
                          posisi == null ? '--' : Geo.utm(posisi.titik),
                          style: AppTypography.telemetrySm.copyWith(color: AppColors.ink),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          kotak('Elevasi', elev == null ? '--' : Fmt.ribuan(elev.round()), 'mdpl'),
                          const SizedBox(width: 8),
                          kotak(
                            'Akurasi GNSS',
                            posisi == null ? '--' : '±${posisi.akurasi.round()}',
                            'm',
                            warna: AppColors.green,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SoftButton(label: 'Salin Koordinat GPS', icon: Symbols.content_copy, onPressed: onSalin),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuKontak extends StatelessWidget {
  const _KartuKontak({required this.kontak, required this.onPanggil});

  final KontakDarurat kontak;
  final VoidCallback onPanggil;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, tombol) = switch (kontak.jenis) {
      0 => (AppColors.navySoft, AppColors.navy, AppColors.navy),
      1 => (AppColors.orangeSoft, AppColors.orangeInk, AppColors.orange),
      _ => (AppColors.redSoft, AppColors.red, AppColors.red),
    };
    final nasional = kontak.jenis == 2;
    return _Kartu(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Icon(kontak.ikon, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kontak.nama, style: AppTypography.titleMd),
                Text(kontak.peran, style: AppTypography.bodySm),
                Text(
                  nasional ? 'Panggilan Darurat: ${kontak.nomor}' : kontak.nomor,
                  style: AppTypography.bodySm.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: AppSpacing.touch,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: tombol,
                minimumSize: const Size(0, AppSpacing.touch),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: AppTypography.labelMd.copyWith(fontSize: 14),
              ),
              onPressed: onPanggil,
              icon: Icon(nasional ? Symbols.emergency_share : Symbols.call, size: 18),
              label: Text(nasional ? kontak.nomor : 'Panggil'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Protokol extends StatelessWidget {
  const _Protokol({required this.ikon, required this.judul, required this.poin});

  final IconData ikon;
  final String judul;
  final List<(String, String)> poin;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          minTileHeight: AppSpacing.touch + 8,
          leading: Icon(ikon, color: AppColors.orange),
          title: Text(judul, style: AppTypography.titleMd.copyWith(fontSize: 16, color: AppColors.ink)),
          childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
          children: [
            for (final (tebal, isi) in poin)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text.rich(
                  TextSpan(
                    style: AppTypography.bodyMd,
                    children: [
                      TextSpan(text: tebal, style: AppTypography.bodyMd.w(700).c(AppColors.ink)),
                      TextSpan(text: isi),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
