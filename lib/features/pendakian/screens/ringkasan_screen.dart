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
import '../../../core/widgets/daftar_grup.dart';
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
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xl),
      children: [
        Text(r.namaGunung, style: AppTypography.headlineMd.c(AppColors.ink)),
        const SizedBox(height: 4),
        Text(
          '${_hari[mulai.weekday - 1]}, ${tanggalPendek(mulai)} · ${_jam(mulai)}–${_jam(selesai)}\n${r.namaJalur}',
          style: AppTypography.bodyMd,
        ),
        const SizedBox(height: AppSpacing.lg),
        GrupDaftar(
          children: [
            SizedBox(
              height: 200,
              width: double.infinity,
              child: r.jejak.length < 2
                  ? Center(child: Text('Jejak terlalu pendek untuk digambar', style: AppTypography.bodySm))
                  : CustomPaint(painter: _JejakPainter(r.jejak)),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Ketinggian', style: AppTypography.bodySm.c(AppColors.telemetryGray))),
                      if (elevMin != null && elevMaks != null)
                        Text(
                          '${Fmt.ribuan(elevMin.round())} → ${Fmt.ribuan(elevMaks.round())} m',
                          style: AppTypography.bodySm.c(AppColors.telemetryGray),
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
                        Text('0 km', style: AppTypography.bodySm),
                        Text(Fmt.km(profil.last.$1), style: AppTypography.bodySm),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const LabelSeksi('Statistik'),
        GrupDaftar(
          children: [
            DeretAngka(
              item: [
                ('Jarak', Fmt.desimal(r.jarakKm), 'km'),
                ('Total waktu', formatDurasi(r.totalWaktu), null),
                ('Bergerak', formatDurasi(r.waktuBergerak), null),
              ],
            ),
            DeretAngka(
              item: [
                ('Naik', '+${Fmt.ribuan(t.naikM.round())}', 'm'),
                ('Turun', '-${Fmt.ribuan(t.turunM.round())}', 'm'),
                ('Tertinggi', elevMaks == null ? '–' : Fmt.ribuan(elevMaks.round()), 'mdpl'),
              ],
            ),
            DeretAngka(
              item: [
                ('Kecepatan rata-rata', Fmt.desimal(r.kecepatanRata), 'km/j'),
                ('Energi (±70 kg)', Fmt.ribuan(r.kalori), 'kkal'),
              ],
            ),
          ],
        ),
        const LabelSeksi('Catatan'),
        GrupDaftar(
          children: [
            BarisNilai(label: 'Titik GPS terekam', nilai: Fmt.ribuan(r.titik.length)),
            BarisNilai(
              label: 'Titik ditandai',
              nilai: r.waypoint.isEmpty ? 'Tidak ada' : '${r.waypoint.length}',
            ),
            BarisNilai(
              label: 'Peringatan jalur',
              nilai: t.jumlahPeringatan == 0 ? 'Tidak ada' : '${t.jumlahPeringatan}',
              warnaNilai: t.jumlahPeringatan == 0 ? AppColors.ink : AppColors.orangeInk,
            ),
          ],
        ),
        if (r.waypoint.isNotEmpty) CatatanGrup(r.waypoint.map((w) => w.nama).take(5).join(' · ')),
        if (foto.isNotEmpty) ...[
          LabelSeksi('Foto (${foto.length})'),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: foto.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Image.file(File(foto[i].fotoPath!), width: 130, height: 96, fit: BoxFit.cover),
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(label: dariRiwayat ? 'Kembali ke Riwayat' : 'Selesai · Lihat Riwayat', onPressed: onSimpan),
        const SizedBox(height: AppSpacing.sm),
        SoftButton(label: 'Bagikan berkas GPX', icon: Symbols.ios_share, expand: true, onPressed: onEkspor),
      ],
    );
  }
}

/// Menggambar jejak rekaman (garis navy) dengan proporsi sesuai bentang aslinya.
class _JejakPainter extends CustomPainter {
  _JejakPainter(this.jejak);

  final List<LatLon> jejak;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = AppColors.card);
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
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (final (titik, warna) in [(jejak.first, AppColors.navy), (jejak.last, AppColors.red)]) {
      canvas.drawCircle(p(titik), 6, Paint()..color = AppColors.white);
      canvas.drawCircle(
        p(titik),
        6,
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
