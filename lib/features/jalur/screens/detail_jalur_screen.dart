import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';


import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_bars.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/chips.dart';
import '../../../core/widgets/daftar_grup.dart';
import '../../../core/widgets/elevation_chart.dart';
import '../../../data/jalur_pengguna.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../bagikan_teks.dart';
import '../perbarui_jalur.dart';
import '../tambah_jalur.dart' show hapusJalurBuatan;
import '../rencana_state.dart';
import '../widgets/pos_timeline.dart';
import '../../peta/widgets/keselamatan_widgets.dart' show bukaRuteBasecamp;
import '../../../core/widgets/tarik_segarkan.dart';
import '../../../features/segarkan_data.dart';

Future<void> _hapus(BuildContext context, WidgetRef ref, Jalur jalur) async {
  if (await hapusJalurBuatan(context, ref, jalur) && context.mounted) context.pop();
}

//// Layar 06 — Detail Jalur.
class DetailJalurScreen extends ConsumerWidget {
  const DetailJalurScreen({super.key, required this.gunungId, required this.jalurId});

  final String gunungId;
  final String jalurId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jalur = ref.watch(jalurProvider(jalurId));
    final gunung = ref.watch(gunungProvider(gunungId));
    if (jalur == null || gunung == null) {
      return const Scaffold(
        appBar: DetailAppBar(title: 'Detail Jalur'),
        body: Center(child: Text('Jalur tidak ditemukan.')),
      );
    }
    final warna = AppColors.trail(jalur.kode);
    final buatan = jalurBuatanPengguna(jalur.id);

    return Scaffold(
      appBar: DetailAppBar(
        title: '',
        onShare: () => bagikanTeks(teksJalur(gunung, jalur), judul: jalur.namaLengkap),
      ),
      body: TarikSegarkan(
        onRefresh: () => segarkanData(ref, gunungId: gunungId),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xl),
          children: [
            Row(
              children: [
                TrailDot(kode: jalur.kode, size: 26),
                const SizedBox(width: 10),
                Expanded(child: Text(jalur.namaLengkap, style: AppTypography.headlineMd.c(AppColors.ink))),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              buatan ? 'Buatan Saya' : 'Jalur resmi',
              style: AppTypography.bodyMd.w(600).c(buatan ? AppColors.navy : AppColors.green),
            ),
            Text('${gunung.nama} · Basecamp ${jalur.basecamp.nama}', style: AppTypography.bodyMd),
            const SizedBox(height: AppSpacing.lg),
            GrupDaftar(
              children: [
                DeretAngka(
                  item: [
                    ('Jarak', Fmt.desimal(jalur.jarakKm), 'km'),
                    ('Naik', '+${Fmt.ribuan(jalur.elevasiNaik)}', 'm'),
                    ('Waktu naik', jalur.waktu, 'jam'),
                  ],
                ),
                DeretAngka(
                  item: [
                    ('Pulang-pergi', Fmt.desimal(jalur.jarakKm * 2), 'km'),
                    ('Sumber air', '${jalur.jumlahSumberAir}', 'titik'),
                    ('Ritme', jalur.ritme.replaceFirst('Ritme ', ''), null),
                  ],
                ),
              ],
            ),
            const LabelSeksi('Profil elevasi'),
            _ProfilElevasi(jalur: jalur, warna: warna),
            LabelSeksi(
              'Pos pendakian',
              aksi: Text('${jalur.pos.length} pos', style: AppTypography.bodyMd.c(AppColors.telemetryGray)),
            ),
            GrupDaftar(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
                  child: PosTimeline(pos: jalur.pos),
                ),
              ],
            ),
            const CatatanGrup('Suhu di puncak bisa turun drastis saat dini hari. Siapkan jaket tahan angin.'),
            const LabelSeksi('Lainnya'),
            GrupDaftar(
              children: [
                if (jalur.pos.firstOrNull?.lokasi != null)
                  BarisDaftar(
                    judul: 'Rute jalan ke basecamp',
                    isi: jalur.basecamp.nama,
                    panah: true,
                    onTap: () => bukaRuteBasecamp(context, ref, jalur.pos.first.lokasi!),
                  ),
                if (buatan) ...[
                  BarisDaftar(
                    judul: 'Perbarui jalur',
                    isi: 'Bila jalur di lapangan berubah',
                    panah: true,
                    onTap: () async {
                      final ok = await perbaruiJalur(context, ref, gunung: gunung, jalurId: jalur.id);
                      if (ok && context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('${jalur.namaLengkap} diperbarui.')));
                      }
                    },
                  ),
                  BarisDaftar(
                    judul: 'Kelola Titik Penting (${jalur.pos.length})',
                    panah: true,
                    onTap: () => context.push(Routes.kelolaTitik(gunungId, jalur.id)),
                  ),
                  BarisDaftar(
                    judul: 'Hapus Jalur Ini',
                    warnaJudul: AppColors.red,
                    onTap: () => _hapus(context, ref, jalur),
                  ),
                ],
              ],
            ),
            if (buatan) CatatanGrup('Sumber: ${jalur.sumber}'),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        footnote: 'Jalur ini dipakai untuk navigasi pos & peringatan di peta',
        child: PrimaryButton(
          label: 'Pilih Jalur Ini',
          onPressed: () {
            ref
                .read(rencanaProvider.notifier)
                .atur(RencanaPendakian(gunungId: gunungId, naikId: jalurId, turunId: jalurId));
            final pesan = ScaffoldMessenger.of(context);
            pesan.showSnackBar(
              SnackBar(
                content: Text(
                  gunung.siapOffline
                      ? '${jalur.namaLengkap} dipilih.'
                      : '${jalur.namaLengkap} dipilih. Paket peta belum diunduh — peta hanya tampil selama ada sinyal.',
                ),
              ),
            );
            context.go(Routes.peta);
          },
        ),
      ),
    );
  }
}

class _ProfilElevasi extends StatelessWidget {
  const _ProfilElevasi({required this.jalur, required this.warna});

  final Jalur jalur;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    final awal = jalur.profil.first.elevasi;
    final akhir = jalur.profil.last.elevasi;
    final tengah = jalur.profil[jalur.profil.length ~/ 2];

    // Penanda: oranye untuk sumber air, merah untuk puncak.
    final markers = <ElevationMarker>[ElevationMarker(0, warna)];
    for (final (i, t) in jalur.profil.indexed) {
      final pos = jalur.pos.where((p) => p.jarakKm == t.km).firstOrNull;
      if (pos?.jenis == JenisPos.sumberAir) markers.add(ElevationMarker(i, AppColors.water));
      if (pos?.jenis == JenisPos.persimpangan || pos?.jenis == JenisPos.titikTemu) {
        markers.add(ElevationMarker(i, warna));
      }
    }
    markers.add(ElevationMarker(jalur.profil.length - 1, AppColors.red, radius: 5.5));

    final mid = ((awal + akhir) / 2 / 50).round() * 50.0;
    final kecil = AppTypography.bodySm.c(AppColors.telemetryGray);
    return GrupDaftar(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('${Fmt.mdpl(awal)} → ${Fmt.mdpl(akhir)}', style: kecil)),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: AppColors.water, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text('Sumber air', style: kecil),
                ],
              ),
              const SizedBox(height: 12),
              ElevationChart(
                height: 150,
                yTicks: [akhir.toDouble(), mid, awal.toDouble()],
                minY: awal - 60,
                maxY: akhir + 40,
                series: [
                  ElevationSeries(
                    points: [for (final t in jalur.profil) (t.km, t.elevasi.toDouble())],
                    color: warna,
                    fill: true,
                    markers: markers,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(left: 44),
                child: Row(
                  children: [
                    Text('Basecamp', style: kecil),
                    const Spacer(),
                    Text(Fmt.km(tengah.km), style: kecil),
                    const Spacer(),
                    Text('Puncak · ${Fmt.km(jalur.jarakKm)}', style: kecil),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
