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
              Text(naik ? 'Naik lewat' : 'Turun lewat', style: AppTypography.headlineSm),
              const SizedBox(height: 12),
              for (final j in jalur)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: AppSpacing.touch,
                  leading: TrailDot(kode: j.kode, size: 32),
                  title: Text(j.basecamp.nama, style: AppTypography.titleMd),
                  subtitle: Text('${Fmt.km(j.jarakKm)} · ${j.waktu} jam naik'),
                  trailing: (naik ? _naikId : _turunId) == j.id
                      ? const Icon(Symbols.check_circle, color: AppColors.navy, fill: 1)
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
      backgroundColor: AppColors.white,
      appBar: DetailAppBar(
        title: 'Rencana Pendakian',
        onShare: () => bagikanTeks(
          teksRencana(gunung, naik, turun, estimasi: '$waktuMin–$waktuMax jam'),
          judul: 'Rencana pendakian ${gunung.nama}',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, AppSpacing.lg),
        children: [
          const EyebrowLabel(text: 'Rute Lintas Jalur (Traverse)', icon: Symbols.alt_route),
          const SizedBox(height: 8),
          Text('Rencana Lintas Jalur', style: AppTypography.headlineMd),
          const SizedBox(height: 4),
          Text(
            'Atur rute naik dan rute turun yang berbeda untuk ekspedisi pendakian optimal.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              children: [
                _TitikCard(
                  label: 'Naik Lewat (Titik Awal)',
                  jalur: naik,
                  naik: true,
                  onTap: () => _pilihJalur(naik: true),
                ),
                SizedBox(
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Divider(),
                      Material(
                        color: AppColors.white,
                        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
                        elevation: 0,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _tukar,
                          child: SizedBox(
                            width: AppSpacing.touch,
                            height: AppSpacing.touch,
                            child: AnimatedRotation(
                              turns: _putar,
                              duration: const Duration(milliseconds: 300),
                              child: const Icon(
                                Symbols.swap_vert,
                                color: AppColors.navy,
                                semanticLabel: 'Tukar naik dan turun',
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _TitikCard(
                  label: 'Turun Lewat (Titik Akhir)',
                  jalur: turun,
                  naik: false,
                  onTap: () => _pilihJalur(naik: false),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _SkemaProfilCard(naik: naik, turun: turun),
          const SizedBox(height: AppSpacing.md),
          if (lintas) _PeringatanBasecamp(naik: naik, turun: turun),
          if (lintas) const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text('Ringkasan Ekspedisi ${lintas ? 'Lintas Jalur' : ''}', style: AppTypography.headlineSm),
              ),
              StatusChip(label: '${gunung.nama.replaceFirst('Gunung ', '')} ${lintas ? 'Traverse' : 'PP'}'),
            ],
          ),
          const SizedBox(height: 12),
          TwoColumnGrid(
            children: [
              MetricTile(
                large: true,
                icon: Symbols.straighten,
                label: 'Total Jarak',
                value: Fmt.desimal(naik.jarakKm + turun.jarakKm),
                caption: 'Kilometer (${lintas ? 'Lintas' : 'PP'})',
                color: AppColors.card,
              ),
              MetricTile(
                large: true,
                icon: Symbols.schedule,
                label: 'Estimasi Waktu',
                value: '$waktuMin–$waktuMax Jam',
                caption: waktuMax > 12 ? 'Rekomendasi 2D1N' : 'Bisa tektok 1 hari',
                color: AppColors.card,
              ),
              MetricTile(
                large: true,
                icon: Symbols.landscape,
                label: 'Titik Tertinggi',
                value: Fmt.ribuan(gunung.ketinggian),
                caption: 'mdpl (Puncak Utama)',
                color: AppColors.card,
              ),
              MetricTile(
                large: true,
                icon: Symbols.water_drop,
                label: 'Air Terakhir',
                value: airTerakhir?.nama.split(' ').take(2).join(' ') ?? '-',
                caption: airTerakhir == null ? null : '${Fmt.mdpl(airTerakhir.elevasi)} (Mata Air Aktif)',
                color: AppColors.card,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.greenSoft,
              borderRadius: AppRadius.card,
              border: Border.all(color: AppColors.green.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle),
                  child: const Icon(Symbols.offline_pin, color: AppColors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lintas
                            ? 'Peta Terpadu ${naik.kode} & ${turun.kode} Siap Offline'
                            : 'Peta Jalur ${naik.kode} Siap Offline',
                        style: AppTypography.titleMd.c(AppColors.green),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Peta & jalur tersimpan (${gunung.ukuranPaketMb} MB)',
                        style: AppTypography.bodyMd.c(AppColors.ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        footnote: 'Rute akan dipakai di layar Peta Navigasi.',
        child: PrimaryButton(
          label: 'Simpan & Mulai Navigasi',
          leadingIcon: Symbols.navigation,
          trailingIcon: Symbols.arrow_forward,
          onPressed: _simpan,
        ),
      ),
    );
  }

  (int, int) _rentang(String waktu) {
    final bagian = waktu.split('–').map(int.parse).toList();
    return (bagian.first, bagian.last);
  }
}

class _TitikCard extends StatelessWidget {
  const _TitikCard({required this.label, required this.jalur, required this.naik, required this.onTap});

  final String label;
  final Jalur jalur;
  final bool naik;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final warna = AppColors.trail(jalur.kode);
    return AppCard.white(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(label.toUpperCase(), style: AppTypography.labelSm.c(AppColors.inkVariant))),
              TrailBadge(kode: jalur.kode, compact: true),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(naik ? Symbols.hiking : Symbols.downhill_skiing, color: warna),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(jalur.basecamp.nama, style: AppTypography.titleMd.copyWith(fontSize: 17)),
                    Text(
                      jalur.basecamp.alamat,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMd,
                    ),
                  ],
                ),
              ),
              const Icon(Symbols.unfold_more, color: AppColors.inkVariant, size: 20),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkemaProfilCard extends StatelessWidget {
  const _SkemaProfilCard({required this.naik, required this.turun});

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
    final warnaTurun = AppColors.orange;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Symbols.insights, color: AppColors.navy),
              const SizedBox(width: 8),
              Expanded(child: Text('Skema Profil Lintasan', style: AppTypography.headlineSm)),
              Text('Elevasi ${Fmt.ribuan(minEl)}m → ${Fmt.ribuan(puncak)}m', style: AppTypography.bodySm),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
            decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Column(
              children: [
                Row(
                  children: [
                    _Legenda(warna: AppColors.trail(naik.kode), teks: 'Naik: Jalur ${naik.kode} (Solid)'),
                    const SizedBox(width: 12),
                    _Legenda(warna: warnaTurun, teks: 'Turun: Jalur ${turun.kode} (Putus-putus)', putus: true),
                  ],
                ),
                const SizedBox(height: 4),
                ElevationChart(
                  height: 140,
                  minY: minEl - 80,
                  maxY: puncak + 60,
                  series: [
                    ElevationSeries(
                      points: naikPts,
                      color: AppColors.trail(naik.kode),
                      fill: true,
                      markers: [
                        ElevationMarker(0, AppColors.trail(naik.kode)),
                        ElevationMarker(naikPts.length - 1, AppColors.trail(naik.kode)),
                      ],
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
                    Text(naik.nama, style: AppTypography.bodySm.copyWith(fontSize: 12, color: AppColors.ink)),
                    const Spacer(),
                    Text('Puncak (${Fmt.ribuan(puncak)}m)', style: AppTypography.bodySm.copyWith(fontSize: 12)),
                    const Spacer(),
                    Text(turun.nama, style: AppTypography.bodySm.copyWith(fontSize: 12, color: AppColors.ink)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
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
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14,
            height: 3,
            decoration: BoxDecoration(
              color: putus ? null : warna,
              border: putus ? Border(top: BorderSide(color: warna, width: 3)) : null,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(teks, overflow: TextOverflow.ellipsis, style: AppTypography.bodySm.copyWith(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _PeringatanBasecamp extends StatelessWidget {
  const _PeringatanBasecamp({required this.naik, required this.turun});

  final Jalur naik;
  final Jalur turun;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.orangeSoft.withValues(alpha: 0.6),
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(color: AppColors.orange, shape: BoxShape.circle),
            child: const Icon(Symbols.warning, color: AppColors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Perhatian: Finish di Basecamp Berbeda!', style: AppTypography.titleMd.copyWith(fontSize: 17)),
                const SizedBox(height: 6),
                Text.rich(
                  TextSpan(
                    style: AppTypography.bodyMd.c(AppColors.orangeInk),
                    children: [
                      TextSpan(text: 'Basecamp ${turun.nama} berjarak '),
                      TextSpan(text: '±38 km jalan darat', style: AppTypography.bodyMd.w(700).c(AppColors.orangeInk)),
                      TextSpan(
                        text:
                            ' dari Basecamp awal ${naik.nama}. Pastikan transportasi jemputan telah dikoordinasikan sebelumnya.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SoftButton(
                  label: 'Kontak Carter / Ojek Lokal Basecamp',
                  icon: Symbols.local_taxi,
                  expand: true,
                  foreground: AppColors.orangeInk,
                  background: AppColors.white,
                  onPressed: () => ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Daftar kontak basecamp tersedia di layar Darurat.'))),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
