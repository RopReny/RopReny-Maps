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
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/cards.dart';
import '../../../core/widgets/chips.dart';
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

/// Layar 06 — Detail Jalur.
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

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: DetailAppBar(
        title: 'Detail Jalur',
        onShare: () => bagikanTeks(teksJalur(gunung, jalur), judul: jalur.namaLengkap),
      ),
      body: TarikSegarkan(
        onRefresh: () => segarkanData(ref, gunungId: gunungId),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, AppSpacing.lg),
          children: [
            Row(
              children: [
                TrailBadge(kode: jalur.kode),
                const Spacer(),
                if (jalurBuatanPengguna(jalur.id))
                  const StatusChip(label: 'Buatan Saya', tone: ChipTone.info, icon: Symbols.person_edit)
                else
                  const StatusChip(label: 'Jalur Resmi', tone: ChipTone.success, icon: Symbols.verified),
              ],
            ),
            const SizedBox(height: 12),
            Text('Detail Jalur ${jalur.nama}', style: AppTypography.headlineMd),
            const SizedBox(height: 4),
            Text('Profil jalur, sumber air, dan urutan pos menuju puncak.', style: AppTypography.bodyMd),
            const SizedBox(height: AppSpacing.md),
            TwoColumnGrid(
              children: [
                MetricTile(
                  large: true,
                  icon: Symbols.straighten,
                  label: 'Jarak',
                  value: Fmt.desimal(jalur.jarakKm),
                  unit: 'km',
                  caption: 'PP ${Fmt.km(jalur.jarakKm * 2)}',
                  color: AppColors.card,
                ),
                MetricTile(
                  large: true,
                  icon: Symbols.trending_up,
                  label: 'Elevasi Naik',
                  value: '+${Fmt.ribuan(jalur.elevasiNaik)}',
                  unit: 'm',
                  caption: 'Total pendakian',
                  color: AppColors.card,
                ),
                MetricTile(
                  large: true,
                  icon: Symbols.schedule,
                  label: 'Estimasi Waktu',
                  value: jalur.waktu,
                  unit: 'Jam',
                  caption: jalur.ritme,
                  color: AppColors.card,
                ),
                _SumberAirTile(jumlah: jalur.jumlahSumberAir),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _ZonaCard(nama: gunung.nama),
            const SizedBox(height: AppSpacing.md),
            _ProfilElevasiCard(jalur: jalur, warna: warna),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(child: Text('Rangkaian Pos Pendakian', style: AppTypography.headlineSm)),
                Text(
                  '${jalur.pos.length} Pos Pemeriksaan',
                  style: AppTypography.labelMd.copyWith(color: AppColors.navy, letterSpacing: 0),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            PosTimeline(pos: jalur.pos),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(color: AppColors.orangeSoft, shape: BoxShape.circle),
                    child: const Icon(Symbols.info, color: AppColors.orangeInk, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PERINGATAN SUHU', style: AppTypography.labelSm.c(AppColors.ink)),
                        const SizedBox(height: 4),
                        Text(
                          'Suhu di area puncak dapat turun hingga 8°C saat dini hari. Siapkan jaket windproof.',
                          style: AppTypography.bodyMd,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (jalur.pos.firstOrNull?.lokasi != null) ...[
              const SizedBox(height: AppSpacing.md),
              SoftButton(
                label: 'Rute Jalan ke Basecamp ${jalur.basecamp.nama}',
                icon: Symbols.directions_car,
                expand: true,
                onPressed: () => bukaRuteBasecamp(context, ref, jalur.pos.first.lokasi!),
              ),
            ],
            if (jalurBuatanPengguna(jalur.id)) ...[
              const SizedBox(height: AppSpacing.md),
              Text('Sumber: ${jalur.sumber}', style: AppTypography.bodySm),
              const SizedBox(height: 10),
              OutlineRowButton(
                label: 'Perbarui Jalur (jalur di lapangan berubah)',
                icon: Symbols.sync,
                onPressed: () async {
                  final ok = await perbaruiJalur(context, ref, gunung: gunung, jalurId: jalur.id);
                  if (ok && context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('${jalur.namaLengkap} diperbarui.')));
                  }
                },
              ),
              const SizedBox(height: 10),
              OutlineRowButton(
                label: 'Kelola Titik Penting (${jalur.pos.length})',
                icon: Symbols.add_location_alt,
                iconColor: AppColors.orange,
                onPressed: () => context.push(Routes.kelolaTitik(gunungId, jalur.id)),
              ),
              const SizedBox(height: 10),
              OutlineRowButton(
                label: 'Hapus Jalur Ini',
                icon: Symbols.delete,
                iconColor: AppColors.red,
                onPressed: () => _hapus(context, ref, jalur),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        footnote: 'Jalur ini dipakai untuk navigasi pos & peringatan di peta',
        child: PrimaryButton(
          label: 'Pilih Jalur Ini',
          leadingIcon: Symbols.navigation,
          trailingIcon: Symbols.arrow_forward,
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

class _SumberAirTile extends StatelessWidget {
  const _SumberAirTile({required this.jumlah});

  final int jumlah;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('SUMBER AIR', style: AppTypography.labelSm)),
              const Icon(Symbols.water_drop, size: 18, color: AppColors.orange),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$jumlah', style: AppTypography.telemetryLg.c(AppColors.orange)),
                TextSpan(text: ' Titik Aktif', style: AppTypography.bodySm.c(AppColors.telemetryGray)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text('Tersedia sepanjang musim', style: AppTypography.bodySm.c(AppColors.green)),
        ],
      ),
    );
  }
}

class _ZonaCard extends StatelessWidget {
  const _ZonaCard({required this.nama});

  final String nama;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.card,
      child: SizedBox(
        height: 140,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/images/hutan_konservasi.jpg', fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x000A1A2E), Color(0xD90A1A2E)],
                ),
              ),
            ),
            Positioned(
              left: 14,
              bottom: 14,
              right: 90,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ZONA HUTAN KONSERVASI',
                    style: AppTypography.labelSm.c(AppColors.white.withValues(alpha: 0.85)),
                  ),
                  const SizedBox(height: 2),
                  Text(nama, style: AppTypography.headlineSm.c(AppColors.white)),
                ],
              ),
            ),
            Positioned(
              right: 14,
              bottom: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppRadius.base),
                  border: Border.all(color: AppColors.white.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Symbols.thermostat, size: 16, color: AppColors.white),
                    const SizedBox(width: 4),
                    Text('14°C', style: AppTypography.labelMd.c(AppColors.white)),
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

class _ProfilElevasiCard extends StatelessWidget {
  const _ProfilElevasiCard({required this.jalur, required this.warna});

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
      if (pos?.jenis == JenisPos.sumberAir) markers.add(ElevationMarker(i, AppColors.orange));
      if (pos?.jenis == JenisPos.persimpangan || pos?.jenis == JenisPos.titikTemu) {
        markers.add(ElevationMarker(i, warna));
      }
    }
    markers.add(ElevationMarker(jalur.profil.length - 1, AppColors.red, radius: 5.5));

    final mid = ((awal + akhir) / 2 / 50).round() * 50.0;
    return AppCard(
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
                    Text('Profil Elevasi', style: AppTypography.headlineSm),
                    Text('${Fmt.mdpl(awal)} → ${Fmt.mdpl(akhir)}', style: AppTypography.bodySm),
                  ],
                ),
              ),
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 6),
                decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text('Sumber Air', style: AppTypography.bodySm),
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
                Text('Basecamp (0 km)', style: AppTypography.bodySm.copyWith(fontSize: 12)),
                const Spacer(),
                Text(Fmt.km(tengah.km), style: AppTypography.bodySm.copyWith(fontSize: 12)),
                const Spacer(),
                Text('Puncak (${Fmt.km(jalur.jarakKm)})', style: AppTypography.bodySm.copyWith(fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
