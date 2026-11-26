import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/geo/geo.dart';
import '../../../core/gpx/gpx.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/cards.dart';
import '../../../core/widgets/chips.dart';
import '../../../core/widgets/elevation_chart.dart';
import '../../../core/widgets/tab_app_bar.dart';
import '../ringkasan_provider.dart';
import '../../../data/providers.dart';

const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

String tanggalPendek(DateTime t) => '${t.day.toString().padLeft(2, '0')} ${_bulan[t.month - 1]} ${t.year}';

String _jam(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Layar 17 — Ringkasan Pendakian dari data rekaman di database lokal.
class RingkasanScreen extends ConsumerWidget {
  const RingkasanScreen({super.key, required this.trackId, this.dariRiwayat = false});

  final String trackId;
  final bool dariRiwayat;

  Future<void> _ekspor(RingkasanPendakian r) async {
    final xml = Gpx.buat(
      nama: '${r.namaGunung} ${tanggalPendek(r.track.mulai)}',
      titik: [for (final t in r.titik) TitikGpx(LatLon(t.lat, t.lon), elevasi: t.elevasi, waktu: t.waktu)],
      waypoint: [
        for (final w in r.waypoint) WaypointGpx(LatLon(w.lat, w.lon), w.nama, elevasi: w.elevasi, catatan: w.catatan),
      ],
    );
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/ropreny_${r.track.id}.gpx');
    await f.writeAsString(xml);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(f.path, mimeType: 'application/gpx+xml')],
        subject: 'Rekaman ${r.namaGunung}',
      ),
    );
  }

  Future<void> _hapus(BuildContext context, WidgetRef ref, int id) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus rekaman ini?'),
        content: const Text('Jejak dan statistik pendakian ini akan dihapus dari perangkat.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red, minimumSize: const Size(96, 48)),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya != true) return;
    await ref.read(databaseProvider).hapusTrack(id);
    if (context.mounted) context.go(Routes.saya);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = int.tryParse(trackId);
    final async = id == null ? const AsyncData<RingkasanPendakian?>(null) : ref.watch(ringkasanProvider(id));
    final r = async.value;

    return Scaffold(
      appBar: BackTitleAppBar(
        title: 'Ringkasan',
        ios: true,
        onBack: () => context.canPop() ? context.pop() : context.go(Routes.saya),
        actions: [
          if (r != null) ...[
            IconButton(tooltip: 'Bagikan GPX', icon: const Icon(Symbols.share), onPressed: () => _ekspor(r)),
            IconButton(
              tooltip: 'Hapus rekaman',
              icon: const Icon(Symbols.delete),
              onPressed: () => _hapus(context, ref, id!),
            ),
          ],
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Gagal memuat rekaman: $e')),
        data: (r) {
          if (r == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text('Rekaman tidak ditemukan.', style: AppTypography.bodyLg),
              ),
            );
          }
          return _Isi(
            r: r,
            dariRiwayat: dariRiwayat,
            onEkspor: () => _ekspor(r),
            onSimpan: () => context.go(Routes.saya),
          );
        },
      ),
    );
  }
}

class _Isi extends StatelessWidget {
  const _Isi({required this.r, required this.dariRiwayat, required this.onEkspor, required this.onSimpan});

  final RingkasanPendakian r;
  final bool dariRiwayat;
  final VoidCallback onEkspor;
  final VoidCallback onSimpan;

  @override
  Widget build(BuildContext context) {
    final t = r.track;
    final mulai = t.mulai;
    final selesai = t.selesai ?? DateTime.now();
    final profil = r.profil;
    final elevMin = profil.isEmpty ? null : profil.map((p) => p.$2).reduce(math.min);
    final elevMaks = t.elevasiMaks ?? (profil.isEmpty ? null : profil.map((p) => p.$2).reduce(math.max));
    final foto = kIsWeb
        ? const []
        : r.waypoint.where((w) => w.fotoPath != null && File(w.fotoPath!).existsSync()).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, AppSpacing.lg),
      children: [
        Text(
          'Rekaman ini sudah tersimpan otomatis di riwayat perangkat.',
          style: AppTypography.bodyMd.copyWith(fontSize: 15),
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard.white(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const StatusChip(label: 'Ekspedisi Selesai', tone: ChipTone.success, icon: Symbols.check_circle),
                  const Spacer(),
                  Text('${r.titik.length} titik GPS', style: AppTypography.bodySm.c(AppColors.ink)),
                ],
              ),
              const SizedBox(height: 10),
              Text(r.namaGunung, style: AppTypography.headlineMd),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (elevMaks != null) StatusChip(label: 'Maks ${Fmt.mdpl(elevMaks.round())}'),
                  Text(r.namaJalur, style: AppTypography.bodyMd),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Symbols.calendar_today, size: 18, color: AppColors.ink),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${_hari[mulai.weekday - 1]}, ${tanggalPendek(mulai)} • ${_jam(mulai)} - ${_jam(selesai)}',
                      style: AppTypography.bodyMd.c(AppColors.ink),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: AppRadius.card,
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 200,
                width: double.infinity,
                child: r.jejak.length < 2
                    ? Center(child: Text('Jejak terlalu pendek untuk digambar', style: AppTypography.bodySm))
                    : CustomPaint(painter: _JejakPainter(r.jejak)),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Symbols.show_chart, size: 18, color: AppColors.ink),
                        const SizedBox(width: 6),
                        Expanded(child: Text('Profil Elevasi Rekaman', style: AppTypography.bodySm.c(AppColors.ink))),
                        if (elevMin != null && elevMaks != null)
                          Text(
                            '${Fmt.ribuan(elevMin.round())}m → ${Fmt.ribuan(elevMaks.round())}m',
                            style: AppTypography.labelMd.copyWith(color: AppColors.ink, letterSpacing: 0),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (profil.length < 2)
                      Text('Belum ada data ketinggian.', style: AppTypography.bodySm)
                    else ...[
                      ElevationChart(
                        height: 90,
                        series: [
                          ElevationSeries(
                            points: profil,
                            color: AppColors.navy,
                            fill: true,
                            markers: [ElevationMarker(profil.length - 1, AppColors.red)],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('0 km', style: AppTypography.bodySm.copyWith(fontSize: 12)),
                          Text(Fmt.km(profil.last.$1), style: AppTypography.bodySm.copyWith(fontSize: 12)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TwoColumnGrid(
          children: [
            MetricTile(
              large: true,
              icon: Symbols.straighten,
              label: 'Total Jarak',
              value: Fmt.desimal(r.jarakKm),
              unit: 'km',
              caption: 'Lintasan terukur GPS',
            ),
            MetricTile(
              large: true,
              icon: Symbols.timer,
              iconColor: AppColors.orange,
              label: 'Total Waktu',
              value: formatDurasi(r.totalWaktu),
              caption: 'Bergerak: ${formatDurasi(r.waktuBergerak)}',
            ),
            MetricTile(
              large: true,
              icon: Symbols.trending_up,
              iconColor: AppColors.green,
              label: 'Elevasi Naik',
              value: '+${Fmt.ribuan(t.naikM.round())}',
              unit: 'm',
              caption: 'Turun: -${Fmt.ribuan(t.turunM.round())} m',
            ),
            MetricTile(
              large: true,
              icon: Symbols.local_fire_department,
              iconColor: AppColors.orangeInk,
              label: 'Energi (perkiraan)',
              value: Fmt.ribuan(r.kalori),
              unit: 'kkal',
              caption: 'Asumsi berat 70 kg',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard.white(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Symbols.military_tech, color: AppColors.orange),
                  const SizedBox(width: 8),
                  Text('Sorotan & Kondisi Rute', style: AppTypography.headlineSm),
                ],
              ),
              const SizedBox(height: 12),
              _Sorotan(
                ikon: Symbols.speed,
                judul: 'Kecepatan Rata-rata',
                isi: 'Saat bergerak',
                kanan: _Angka(Fmt.desimal(r.kecepatanRata), 'km/j'),
              ),
              _Sorotan(
                ikon: Symbols.altitude,
                judul: 'Titik Tertinggi',
                isi: 'Ketinggian maksimum rekaman',
                kanan: _Angka(elevMaks == null ? '--' : Fmt.ribuan(elevMaks.round()), 'mdpl'),
              ),
              _Sorotan(
                ikon: Symbols.add_location_alt,
                judul: 'Titik Ditandai',
                isi: r.waypoint.isEmpty ? 'Tidak ada waypoint' : r.waypoint.map((w) => w.nama).take(3).join(', '),
                kanan: StatusChip(label: '${r.waypoint.length} Titik'),
              ),
              _Sorotan(
                ikon: Symbols.verified_user,
                judul: 'Status Integritas Jalur',
                isi: '${t.jumlahPeringatan} peringatan deviasi / percabangan',
                kanan: StatusChip(
                  label: t.jumlahPeringatan == 0 ? 'Tuntas Aman' : 'Ada Peringatan',
                  tone: t.jumlahPeringatan == 0 ? ChipTone.success : ChipTone.warning,
                ),
              ),
            ],
          ),
        ),
        if (foto.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Foto Dokumentasi (${foto.length} Foto)',
            style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.ink, letterSpacing: 0),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: foto.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.base),
                child: Image.file(File(foto[i].fotoPath!), width: 130, height: 96, fit: BoxFit.cover),
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        SoftButton(label: 'Bagikan Berkas GPX', icon: Symbols.download_for_offline, onPressed: onEkspor),
        const SizedBox(height: 10),
        PrimaryButton(
          label: dariRiwayat ? 'Kembali ke Riwayat' : 'Selesai · Lihat Riwayat',
          leadingIcon: Symbols.inventory_2,
          onPressed: onSimpan,
        ),
      ],
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka(this.nilai, this.unit);

  final String nilai;
  final String unit;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: nilai, style: AppTypography.telemetryMd.c(AppColors.ink)),
        TextSpan(text: ' $unit', style: AppTypography.bodySm),
      ],
    ),
  );
}

class _Sorotan extends StatelessWidget {
  const _Sorotan({required this.ikon, required this.judul, required this.isi, required this.kanan});

  final IconData ikon;
  final String judul;
  final String isi;
  final Widget kanan;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.md)),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(color: AppColors.surfaceHigh, shape: BoxShape.circle),
          child: Icon(ikon, size: 18, color: AppColors.ink),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: AppTypography.labelMd.copyWith(fontSize: 13, color: AppColors.ink, letterSpacing: 0)),
              Text(isi, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTypography.bodySm),
            ],
          ),
        ),
        const SizedBox(width: 8),
        kanan,
      ],
    ),
  );
}

/// Menggambar jejak rekaman (navy + oranye putus-putus) dengan proporsi sesuai bentang aslinya.
class _JejakPainter extends CustomPainter {
  _JejakPainter(this.jejak);

  final List<LatLon> jejak;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = AppColors.mapBackground);
    final lats = jejak.map((p) => p.lat), lons = jejak.map((p) => p.lon);
    final minLat = lats.reduce(math.min), maxLat = lats.reduce(math.max);
    final minLon = lons.reduce(math.min), maxLon = lons.reduce(math.max);
    final kx = math.cos(minLat * math.pi / 180);
    final lebar = math.max((maxLon - minLon) * kx, 1e-6);
    final tinggi = math.max(maxLat - minLat, 1e-6);
    const pad = 24.0;
    final skala = math.min((s.width - pad * 2) / lebar, (s.height - pad * 2) / tinggi);
    final ox = (s.width - lebar * skala) / 2, oy = (s.height - tinggi * skala) / 2;
    Offset p(LatLon q) => Offset(ox + (q.lon - minLon) * kx * skala, oy + (maxLat - q.lat) * skala);

    final path = Path()..moveTo(p(jejak.first).dx, p(jejak.first).dy);
    for (final q in jejak.skip(1)) {
      final o = p(q);
      path.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.navy
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final oranye = Paint()
      ..color = AppColors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), oranye);
      }
    }
    for (final (titik, warna) in [(jejak.first, AppColors.navy), (jejak.last, AppColors.red)]) {
      canvas.drawCircle(p(titik), 7, Paint()..color = AppColors.white);
      canvas.drawCircle(
        p(titik),
        7,
        Paint()
          ..color = warna
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _JejakPainter old) => old.jejak != jejak;
}
