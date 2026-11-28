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
import '../../../core/widgets/daftar_grup.dart';
import '../../../core/widgets/elevation_chart.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../bagikan_teks.dart';
import '../rencana_state.dart';

/// Layar 08 — Rencana Pendakian (lintas jalur naik–turun).
class RencanaPendakianScreen extends ConsumerStatefulWidget {
  const RencanaPendakianScreen({super.key, required this.gunungId});

  final String gunungId;

  @override
  ConsumerState<RencanaPendakianScreen> createState() => _RencanaPendakianScreenState();
}

class _RencanaPendakianScreenState extends ConsumerState<RencanaPendakianScreen> {
  late String _naikId;
  late String _turunId;
  double _putar = 0;
  bool _siap = false;

  @override
  void initState() {
    super.initState();
    final jalur = ref.read(jalurGunungProvider(widget.gunungId));
    final ada = ref.read(rencanaProvider);
    if (ada != null && ada.gunungId == widget.gunungId) {
      _naikId = ada.naikId;
      _turunId = ada.turunId;
    } else if (jalur.isNotEmpty) {
      _naikId = jalur.first.id;
      _turunId = jalur.length > 1 ? jalur[1].id : jalur.first.id;
    }
    _siap = jalur.isNotEmpty;
  }

  void _tukar() => setState(() {
    final naik = _naikId;
    _naikId = _turunId;
    _turunId = naik;
    _putar += 0.5;
  });

  Future<void> _pilihJalur({required bool naik}) async {
    final jalur = ref.read(jalurGunungProvider(widget.gunungId));
    final terpilih = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(naik ? 'Naik lewat' : 'Turun lewat', style: AppTypography.headlineSm.c(AppColors.ink)),
              const SizedBox(height: 12),
              for (final j in jalur)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: AppSpacing.touch,
                  leading: TrailDot(kode: j.kode, size: 24),
                  title: Text(j.basecamp.nama, style: AppTypography.bodyLg.w(500).c(AppColors.ink)),
                  subtitle: Text('${Fmt.km(j.jarakKm)} · ${j.waktu} jam naik', style: AppTypography.bodyMd),
                  trailing: (naik ? _naikId : _turunId) == j.id
                      ? const Icon(Symbols.check, color: AppColors.navy, weight: 600)
                      : null,
                  onTap: () => Navigator.pop(context, j.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (terpilih == null) return;
    setState(() => naik ? _naikId = terpilih : _turunId = terpilih);
  }

  void _simpan() {
    ref
        .read(rencanaProvider.notifier)
        .atur(RencanaPendakian(gunungId: widget.gunungId, naikId: _naikId, turunId: _turunId));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rencana pendakian disimpan.')));
    context.go(Routes.peta);
  }

  @override
  Widget build(BuildContext context) {
    final gunung = ref.watch(gunungProvider(widget.gunungId));
    if (!_siap || gunung == null) {
      return const Scaffold(
        appBar: DetailAppBar(title: 'Rencana Pendakian'),
        body: Center(child: Text('Belum ada data jalur untuk gunung ini.')),
      );
    }
    final naik = ref.watch(jalurProvider(_naikId))!;
    final turun = ref.watch(jalurProvider(_turunId))!;
    final lintas = naik.id != turun.id;

    // Estimasi waktu turun ≈ 60% waktu naik.
    final (naikMin, naikMax) = _rentang(naik.waktu);
    final (tMin, tMax) = _rentang(turun.waktu);
    final waktuMin = naikMin + (tMin * 0.6).round();
    final waktuMax = naikMax + (tMax * 0.6).round();
    final airTerakhir = [...naik.pos, ...turun.pos]
        .where((p) => p.jenis == JenisPos.sumberAir)
        .fold<PosPendakian?>(null, (a, b) => a == null || b.elevasi > a.elevasi ? b : a);

    return Scaffold(
      appBar: DetailAppBar(
        title: 'Rencana Pendakian',
        onShare: () => bagikanTeks(
          teksRencana(gunung, naik, turun, estimasi: '$waktuMin–$waktuMax jam'),
          judul: 'Rencana pendakian ${gunung.nama}',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xl),
        children: [
          Text(lintas ? 'Lintas jalur' : 'Naik & turun jalur sama', style: AppTypography.headlineMd.c(AppColors.ink)),
          Text(gunung.nama, style: AppTypography.bodyMd.c(AppColors.telemetryGray)),
          const LabelSeksi('Rute'),
          GrupDaftar(
            children: [
              _BarisTitik(label: 'Naik lewat', jalur: naik, onTap: () => _pilihJalur(naik: true)),
              _BarisTitik(label: 'Turun lewat', jalur: turun, onTap: () => _pilihJalur(naik: false)),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: AppColors.navy),
              onPressed: _tukar,
              icon: AnimatedRotation(
                turns: _putar,
                duration: const Duration(milliseconds: 300),
                child: const Icon(Symbols.swap_vert, size: 20),
              ),
              label: const Text('Tukar naik & turun'),
            ),
          ),
          if (lintas) _PeringatanBasecamp(naik: naik, turun: turun),
          const LabelSeksi('Profil lintasan'),
          _SkemaProfil(naik: naik, turun: turun),
          const LabelSeksi('Ringkasan'),
          GrupDaftar(
            children: [
              DeretAngka(
                item: [
                  ('Total jarak', Fmt.desimal(naik.jarakKm + turun.jarakKm), 'km'),
                  ('Estimasi waktu', '$waktuMin–$waktuMax', 'jam'),
                ],
              ),
              DeretAngka(
                item: [
                  ('Titik tertinggi', Fmt.ribuan(gunung.ketinggian), 'mdpl'),
                  ('Air terakhir', airTerakhir == null ? '–' : Fmt.ribuan(airTerakhir.elevasi), 'mdpl'),
                ],
              ),
            ],
          ),
          CatatanGrup(
            [
              waktuMax > 12 ? 'Disarankan 2 hari 1 malam.' : 'Bisa tektok dalam 1 hari.',
              if (airTerakhir != null) 'Air terakhir di ${airTerakhir.nama}.',
              gunung.siapOffline
                  ? 'Peta tersimpan offline (${gunung.ukuranPaketMb} MB).'
                  : 'Peta belum diunduh — unduh sebelum berangkat.',
            ].join(' '),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        footnote: 'Rute akan dipakai di layar Peta Navigasi.',
        child: PrimaryButton(label: 'Simpan & Mulai Navigasi', onPressed: _simpan),
      ),
    );
  }

  (int, int) _rentang(String waktu) {
    final bagian = waktu.split('–').map(int.parse).toList();
    return (bagian.first, bagian.last);
  }
}

class _BarisTitik extends StatelessWidget {
  const _BarisTitik({required this.label, required this.jalur, required this.onTap});

  final String label;
  final Jalur jalur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => BarisDaftar(
    awal: TrailDot(kode: jalur.kode, size: 24),
    judul: '$label ${jalur.nama}',
    isi: jalur.basecamp.alamat,
    akhir: const Icon(Symbols.unfold_more, color: AppColors.outline, size: 20),
    onTap: onTap,
  );
}

class _SkemaProfil extends StatelessWidget {
  const _SkemaProfil({required this.naik, required this.turun});

  final Jalur naik;
  final Jalur turun;

  @override
  Widget build(BuildContext context) {
    // Naik: 0 → 0,5 ; turun: 0,5 → 1 (profil jalur turun dibalik).
    final naikPts = [for (final t in naik.profil) (t.km / naik.jarakKm * 0.5, t.elevasi.toDouble())];
    final turunPts = [
      for (final t in turun.profil.reversed) (0.5 + (1 - t.km / turun.jarakKm) * 0.5, t.elevasi.toDouble()),
    ];
    final minEl = [naik.profil.first.elevasi, turun.profil.first.elevasi].reduce((a, b) => a < b ? a : b);
    final puncak = naik.profil.last.elevasi;
    final warnaNaik = AppColors.trail(naik.kode);
    final warnaTurun = naik.kode == turun.kode ? AppColors.orange : AppColors.trail(turun.kode);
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
                  _Legenda(warna: warnaNaik, teks: 'Naik'),
                  const SizedBox(width: 16),
                  _Legenda(warna: warnaTurun, teks: 'Turun', putus: true),
                  const Spacer(),
                  Text('${Fmt.ribuan(minEl)} → ${Fmt.ribuan(puncak)} m', style: kecil),
                ],
              ),
              const SizedBox(height: 8),
              ElevationChart(
                height: 140,
                minY: minEl - 80,
                maxY: puncak + 60,
                series: [
                  ElevationSeries(
                    points: naikPts,
                    color: warnaNaik,
                    fill: true,
                    markers: [ElevationMarker(0, warnaNaik), ElevationMarker(naikPts.length - 1, warnaNaik)],
                  ),
                  ElevationSeries(
                    points: turunPts,
                    color: warnaTurun,
                    dashed: true,
                    fill: true,
                    markers: [ElevationMarker(turunPts.length - 1, warnaTurun)],
                  ),
                ],
              ),
              Row(
                children: [
                  Text(naik.nama, style: kecil),
                  const Spacer(),
                  Text('Puncak', style: kecil),
                  const Spacer(),
                  Text(turun.nama, style: kecil),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda({required this.warna, required this.teks, this.putus = false});

  final Color warna;
  final String teks;
  final bool putus;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (putus)
          for (var k = 0; k < 3; k++)
            Container(width: 4, height: 3, margin: const EdgeInsets.only(right: 2), color: warna)
        else
          Container(width: 16, height: 3, color: warna),
        const SizedBox(width: 6),
        Text(teks, style: AppTypography.bodySm.c(AppColors.inkVariant)),
      ],
    );
  }
}

class _PeringatanBasecamp extends StatelessWidget {
  const _PeringatanBasecamp({required this.naik, required this.turun});

  final Jalur naik;
  final Jalur turun;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: InfoBanner(
        ikon: Symbols.warning,
        judul: 'Turun di basecamp berbeda',
        isi:
            'Kamu mulai di basecamp ${naik.basecamp.nama} dan selesai di ${turun.basecamp.nama}. '
            'Atur jemputan atau transportasi pulang sebelum berangkat. Kontak basecamp ada di layar Darurat.',
      ),
    );
  }
}
