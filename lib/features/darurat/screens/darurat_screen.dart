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
import '../../../core/widgets/daftar_grup.dart';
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

//// Layar 16 — Darurat SOS: koordinat SAR, SMS lokasi, sinyal tanpa pulsa, kontak, panduan.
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

    Future<void> salin() async {
      await Clipboard.setData(
        ClipboardData(
          text: posisi == null ? 'Lokasi belum tersedia' : '${Geo.dmsLengkap(posisi.titik)} (${Geo.desimal(posisi.titik)})',
        ),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Koordinat disalin ke papan klip.')));
      }
    }

    return Scaffold(
      appBar: BackTitleAppBar(
        title: 'Darurat',
        onBack: () => context.canPop() ? context.pop() : context.go(Routes.peta),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xl),
        children: [
          _Koordinat(namaGunung: namaGunung),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: 'Kirim SMS lokasi',
            leadingIcon: Symbols.sms,
            color: AppColors.red,
            onPressed: () => _buka(
              context,
              Uri.parse('sms:?body=${Uri.encodeComponent(pesan)}'),
              'Aplikasi SMS tidak tersedia di perangkat ini.',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SoftButton(label: 'Salin koordinat', icon: Symbols.content_copy, expand: true, onPressed: salin),
          const LabelSeksi('Isi SMS'),
          GrupDaftar(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  pesan,
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const CatatanGrup('Format ringkas, tetap terkirim dengan sinyal 1 bar tanpa paket data.'),
          const LabelSeksi('Sinyal tanpa pulsa'),
          const _AlatSinyal(),
          const CatatanGrup('Pola SOS internasional (··· ––– ···) agar tim SAR yang mendekat bisa melihat & mendengarmu.'),
          const LabelSeksi('Kontak darurat'),
          GrupDaftar(
            children: [
              for (final k in KontakDaruratKatalog.kontak)
                BarisDaftar(
                  judul: k.nama,
                  isi: '${k.peran} · ${k.nomor}',
                  akhir: IconButton.filled(
                    tooltip: 'Panggil ${k.nama}',
                    style: IconButton.styleFrom(
                      backgroundColor: k.jenis == 2 ? AppColors.red : AppColors.navy,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => _buka(
                      context,
                      Uri(scheme: 'tel', path: k.nomor.replaceAll(RegExp(r'[^0-9+]'), '')),
                      'Panggilan tidak tersedia di perangkat ini.',
                    ),
                    icon: const Icon(Symbols.call, color: AppColors.white, size: 20),
                  ),
                ),
            ],
          ),
          const LabelSeksi('Panduan bertahan hidup'),
          const GrupDaftar(
            children: [
              _Protokol(
                judul: 'Sinyal peluit & senter',
                poin: [
                  (
                    'Tiup peluit 3 kali',
                    ' (jeda 1 detik per tiupan). Berhenti 1 menit penuh, lalu ulangi. Tiga sinyal adalah tanda '
                        'bahaya universal.',
                  ),
                  (
                    'Malam hari:',
                    ' sorotkan senter ke arah punggungan 3 kilatan cepat, jeda 1 menit, ulangi. Jangan menyinari '
                        'kokpit helikopter.',
                  ),
                ],
              ),
              _Protokol(
                judul: 'Gejala hipotermia',
                poin: [
                  (
                    'Ganti pakaian basah:',
                    ' isolasi tubuh dari tanah basah dengan matras dan selimut darurat.',
                  ),
                  (
                    'Hangatkan inti tubuh:',
                    ' beri minuman manis hangat bila sadar penuh. Letakkan botol air hangat di lipatan paha dan '
                        'ketiak.',
                  ),
                  (
                    'Jangan:',
                    ' menggosok tangan/kaki dengan kasar atau memberi kafein berlebih.',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Koordinat saat ini dalam format SAR (DMS) — informasi terpenting di layar ini.
class _Koordinat extends ConsumerWidget {
  const _Koordinat({required this.namaGunung});

  final String namaGunung;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posisi = ref.watch(posisiProvider).value;
    final elev = ref.watch(ketinggianProvider).meter ?? posisi?.elevasi;
    final utm = ref.watch(pengaturanProvider.select((p) => p.format)) == FormatKoordinat.utm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: posisi == null ? AppColors.red : AppColors.green,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                posisi == null ? 'Menunggu lokasi GPS…' : 'Koordinat siap dibagikan',
                style: AppTypography.bodyMd.w(600).c(posisi == null ? AppColors.red : AppColors.ink),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Lokasi kamu · DMS (format SAR)', style: AppTypography.bodySm.c(AppColors.telemetryGray)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: SelectableText(
            posisi == null ? 'Mencari sinyal GPS…' : Geo.dmsLengkap(posisi.titik),
            style: AppTypography.telemetryLg.copyWith(fontSize: 26),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GrupDaftar(
          children: [
            BarisNilai(label: 'Desimal', nilai: posisi == null ? '–' : Geo.desimal(posisi.titik)),
            // Format pilihan di Pengaturan (UTM untuk peta kertas/kompas) ikut ditampilkan.
            if (utm) BarisNilai(label: 'UTM', nilai: posisi == null ? '–' : Geo.utm(posisi.titik)),
            BarisNilai(label: 'Ketinggian', nilai: elev == null ? '–' : Fmt.mdpl(elev.round())),
            BarisNilai(label: 'Akurasi GPS', nilai: posisi == null ? '–' : '±${posisi.akurasi.round()} m'),
            BarisNilai(label: 'Gunung', nilai: namaGunung),
          ],
        ),
      ],
    );
  }
}

/// Senter SOS & peluit SOS: sinyal darurat yang bekerja tanpa sinyal seluler.
class _AlatSinyal extends ConsumerWidget {
  const _AlatSinyal();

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
      child: Semantics(
        toggled: aktif,
        child: Material(
          color: aktif ? AppColors.red : AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.card,
            side: BorderSide(color: aktif ? AppColors.red : AppColors.border),
          ),
          child: InkWell(
            customBorder: const RoundedRectangleBorder(borderRadius: AppRadius.card),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(ikon, color: aktif ? AppColors.white : AppColors.red, size: 26, fill: aktif ? 1 : 0),
                  const SizedBox(height: AppSpacing.sm),
                  Text(judul, style: AppTypography.bodyLg.w(600).c(aktif ? AppColors.white : AppColors.ink)),
                  Text(
                    aktif ? 'Aktif · ketuk untuk matikan' : isi,
                    style: AppTypography.bodySm.c(aktif ? AppColors.white : AppColors.inkVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Column(
      children: [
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
            const SizedBox(width: AppSpacing.sm),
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
        if (s.peluit) const CatatanGrup('Naikkan volume media ke maksimal.'),
      ],
    );
  }
}

class _Protokol extends StatelessWidget {
  const _Protokol({required this.judul, required this.poin});

  final String judul;
  final List<(String, String)> poin;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        minTileHeight: AppSpacing.touch,
        tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        iconColor: AppColors.outline,
        collapsedIconColor: AppColors.outline,
        title: Text(judul, style: AppTypography.bodyLg.w(500).c(AppColors.ink)),
        childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.sm),
        children: [
          for (final (tebal, isi) in poin)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text.rich(
                TextSpan(
                  style: AppTypography.bodyMd,
                  children: [
                    TextSpan(text: tebal, style: AppTypography.bodyMd.w(600).c(AppColors.ink)),
                    TextSpan(text: isi),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
