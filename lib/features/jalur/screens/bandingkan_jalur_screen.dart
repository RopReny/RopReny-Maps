import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_bars.dart';
import '../../../core/widgets/daftar_grup.dart';
import '../../../core/widgets/chips.dart';
import '../../../core/widgets/elevation_chart.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';

//// Layar 07 — Bandingkan Jalur.
class BandingkanJalurScreen extends ConsumerWidget {
  const BandingkanJalurScreen({super.key, required this.gunungId});

  final String gunungId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jalur = ref.watch(jalurGunungProvider(gunungId));
    final gunung = ref.watch(gunungProvider(gunungId));
    if (jalur.isEmpty || gunung == null) {
      return const Scaffold(
        appBar: DetailAppBar(title: 'Bandingkan Jalur'),
        body: Center(child: Text('Belum ada data jalur untuk dibandingkan.')),
      );
    }
    void pilih(Jalur j) => context.push(Routes.detailJalur(gunungId, j.id));

    return Scaffold(
      appBar: const DetailAppBar(title: 'Bandingkan Jalur'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xl),
        children: [
          Text('${jalur.length} jalur ke puncak', style: AppTypography.headlineMd.c(AppColors.ink)),
          Text(
            '${gunung.nama} · ${Fmt.mdpl(gunung.ketinggian)}',
            style: AppTypography.bodyMd.c(AppColors.telemetryGray),
          ),
          const LabelSeksi('Profil elevasi'),
          _ProfilGabungan(jalur: jalur),
          const LabelSeksi('Perbandingan'),
          _Tabel(jalur: jalur, onPilih: pilih),
          const CatatanGrup('Angka tebal hijau = paling ringan di antara jalur yang dibandingkan.'),
          const LabelSeksi('Cocok untuk'),
          GrupDaftar(
            children: [
              for (final j in jalur)
                BarisDaftar(
                  awal: TrailDot(kode: j.kode, size: 22),
                  judul: j.rekomendasiProfil,
                  isi: j.rekomendasiDeskripsi,
                  panah: true,
                  onTap: () => pilih(j),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfilGabungan extends StatelessWidget {
  const _ProfilGabungan({required this.jalur});

  final List<Jalur> jalur;

  @override
  Widget build(BuildContext context) {
    // Sumbu X dinormalkan (0–1) agar semua jalur sejajar di puncak.
    final series = [
      for (final j in jalur)
        ElevationSeries(
          points: [for (final t in j.profil) (t.km / j.jarakKm, t.elevasi.toDouble())],
          color: AppColors.trail(j.kode),
          dashed: j.kode == 'C',
          width: 2.5,
          markers: [ElevationMarker(j.profil.length - 1, AppColors.trail(j.kode), radius: 3.5)],
        ),
    ];
    return GrupDaftar(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ElevationChart(height: 160, series: series),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  for (final j in jalur)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 16, height: 3, color: AppColors.trail(j.kode)),
                        const SizedBox(width: 6),
                        Text('${j.kode} · ${j.nama}', style: AppTypography.bodySm.c(AppColors.inkVariant)),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Jarak dinormalkan: awal → puncak', style: AppTypography.bodySm.c(AppColors.telemetryGray)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tabel perbandingan: label di atas, nilai per jalur dalam kolom; nilai paling ringan ditebalkan hijau.
class _Tabel extends StatelessWidget {
  const _Tabel({required this.jalur, required this.onPilih});

  final List<Jalur> jalur;
  final ValueChanged<Jalur> onPilih;

  int _jamMin(Jalur j) => int.tryParse(j.waktu.split('–').first) ?? 0;

  List<(String, bool)> _nilai<T extends num>(T Function(Jalur) n, String Function(Jalur) teks, {bool kecil = true}) {
    final vals = jalur.map(n).toList();
    final best = kecil ? vals.reduce((a, b) => a < b ? a : b) : vals.reduce((a, b) => a > b ? a : b);
    return [for (final j in jalur) (teks(j), n(j) == best)];
  }

  @override
  Widget build(BuildContext context) {
    final baris = <(String, List<(String, bool)>)>[
      ('Jarak', _nilai((j) => j.jarakKm, (j) => Fmt.km(j.jarakKm))),
      ('Naik', _nilai((j) => j.elevasiNaik, (j) => '+${Fmt.ribuan(j.elevasiNaik)} m')),
      ('Waktu naik', _nilai(_jamMin, (j) => '${j.waktu} jam')),
      ('Sumber air', _nilai((j) => j.jumlahSumberAir, (j) => '${j.jumlahSumberAir} titik', kecil: false)),
      ('Kemiringan', _nilai((j) => j.kemiringan, (j) => '${j.kemiringan}° · ${j.kemiringanLabel}')),
      ('Kesulitan', [for (final j in jalur) ('${j.kesulitan} · ${j.grade}', false)]),
      ('Sinyal seluler', [for (final j in jalur) (j.batasSinyal, false)]),
    ];

    Widget kolom(List<Widget> isi) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, w) in isi.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(child: w),
          ],
        ],
      ),
    );

    return GrupDaftar(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: kolom([
            for (final j in jalur)
              Row(
                children: [
                  TrailDot(kode: j.kode, size: 20),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      j.nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMd.w(600).c(AppColors.ink),
                    ),
                  ),
                ],
              ),
          ]),
        ),
        for (final (label, sel) in baris)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, 4),
                  child: Text(label, style: AppTypography.bodySm.c(AppColors.telemetryGray)),
                ),
                kolom([
                  for (final (teks, unggul) in sel)
                    Text(
                      teks,
                      style: AppTypography.bodyMd
                          .w(unggul ? 700 : 500)
                          .c(unggul ? AppColors.green : AppColors.ink)
                          .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                ]),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: kolom([
            for (final j in jalur)
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44), padding: EdgeInsets.zero),
                onPressed: () => onPilih(j),
                child: Text('Pilih ${j.kode}'),
              ),
          ]),
        ),
      ],
    );
  }
}
