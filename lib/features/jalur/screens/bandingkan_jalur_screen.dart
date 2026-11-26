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

/// Layar 07 — Bandingkan Jalur.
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
    final favorit = jalur.first;
    void pilih(Jalur j) => context.push(Routes.detailJalur(gunungId, j.id));

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: const DetailAppBar(title: 'Bandingkan Jalur'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, AppSpacing.lg),
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: EyebrowLabel(text: 'Analisis Ekspedisi', pill: true),
          ),
          const SizedBox(height: 12),
          Text('Bandingkan Jalur', style: AppTypography.headlineMd),
          const SizedBox(height: 4),
          Text('Pilih rute terbaik berdasarkan jarak, elevasi, dan kesiapan tim.', style: AppTypography.bodyMd),
          const SizedBox(height: AppSpacing.md),
          _ProfilGabunganCard(jalur: jalur, puncak: gunung.ketinggian),
          const SizedBox(height: AppSpacing.md),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, j) in jalur.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _KolomJalur(jalur: j, utama: j == favorit, onPilih: () => pilih(j)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(child: Text('Matriks Parameter', style: AppTypography.headlineSm)),
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                'Indikator Terunggul',
                style: AppTypography.labelMd.copyWith(color: AppColors.green, letterSpacing: 0),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MatriksParameter(jalur: jalur),
          const SizedBox(height: AppSpacing.lg),
          Text('Rekomendasi Profil Tim', style: AppTypography.headlineSm),
          const SizedBox(height: 12),
          for (final j in jalur) ...[_RekomendasiCard(jalur: j, onTap: () => pilih(j)), const SizedBox(height: 12)],
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        header: Row(
          children: [
            Text('Pilihan Ideal Sistem', style: AppTypography.bodySm.w(500)),
            const Spacer(),
            const Icon(Symbols.verified, size: 16, color: AppColors.green),
            const SizedBox(width: 4),
            Text(
              'Tingkat Rekomendasi 94%',
              style: AppTypography.labelMd.copyWith(color: AppColors.green, letterSpacing: 0),
            ),
          ],
        ),
        child: PrimaryButton(
          label: 'Pilih Jalur Favorit (Jalur ${favorit.kode})',
          leadingIcon: Symbols.flag,
          onPressed: () => pilih(favorit),
        ),
      ),
    );
  }
}

class _ProfilGabunganCard extends StatelessWidget {
  const _ProfilGabunganCard({required this.jalur, required this.puncak});

  final List<Jalur> jalur;
  final int puncak;

  @override
  Widget build(BuildContext context) {
    // Sumbu X dinormalkan (0–1) agar ketiga jalur sejajar di puncak.
    final series = [
      for (final j in jalur)
        ElevationSeries(
          points: [for (final t in j.profil) (t.km / j.jarakKm, t.elevasi.toDouble())],
          color: AppColors.trail(j.kode),
          dashed: j.kode == 'C',
          width: 2.5,
          markers: [ElevationMarker(j.profil.length - 1, AppColors.navy, radius: 3.5)],
        ),
    ];
    final a = jalur.first;
    final pos8 = a.pos.where((p) => p.jenis == JenisPos.persimpangan).firstOrNull;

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
                    Text('PROFIL ELEVASI GABUNGAN', style: AppTypography.labelSm),
                    const SizedBox(height: 2),
                    Text('Perbandingan ${jalur.length} Rute', style: AppTypography.headlineSm),
                  ],
                ),
              ),
              StatusChip(label: 'Puncak ${Fmt.mdpl(puncak)}', icon: Symbols.explore, tone: ChipTone.warning),
            ],
          ),
          const SizedBox(height: 12),
          ElevationChart(
            height: 160,
            series: series,
            highlightX: pos8 == null ? null : pos8.jarakKm / a.jarakKm,
            highlightLabel: pos8 == null
                ? null
                : '● ${pos8.nama.split(' ').take(2).join(' ')} (${Fmt.mdpl(pos8.elevasi)})',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              for (final j in jalur)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      child: j.kode == 'C'
                          ? Row(
                              children: [
                                for (var k = 0; k < 3; k++)
                                  Container(
                                    width: 4,
                                    height: 3,
                                    margin: const EdgeInsets.only(right: 2),
                                    color: AppColors.trail(j.kode),
                                  ),
                              ],
                            )
                          : Container(height: 3, color: AppColors.trail(j.kode)),
                    ),
                    const SizedBox(width: 6),
                    Text('Jalur ${j.kode}', style: AppTypography.bodySm.copyWith(color: AppColors.ink)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KolomJalur extends StatelessWidget {
  const _KolomJalur({required this.jalur, required this.utama, required this.onPilih});

  final Jalur jalur;
  final bool utama;
  final VoidCallback onPilih;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        children: [
          TrailBadge(kode: jalur.kode, compact: true),
          const SizedBox(height: 6),
          Text(
            jalur.nama,
            textAlign: TextAlign.center,
            style: AppTypography.bodySm.copyWith(color: AppColors.ink),
          ),
          const Spacer(),
          const SizedBox(height: 8),
          Material(
            color: utama ? AppColors.navy : AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(AppRadius.base),
            child: InkWell(
              onTap: onPilih,
              borderRadius: BorderRadius.circular(AppRadius.base),
              child: SizedBox(
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Pilih ${jalur.kode}',
                      style: AppTypography.labelMd.copyWith(
                        letterSpacing: 0,
                        color: utama ? AppColors.white : AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Symbols.arrow_forward, size: 16, color: utama ? AppColors.white : AppColors.ink),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sel matriks: nilai utama, satuan/keterangan, dan penanda terunggul.
typedef _Sel = ({String nilai, String? sub, bool unggul, Color? warna, IconData? ikon});

class _MatriksParameter extends StatelessWidget {
  const _MatriksParameter({required this.jalur});

  final List<Jalur> jalur;

  int _jamMin(Jalur j) => int.parse(j.waktu.split('–').first);

  List<_Sel> _baris<T extends num>(
    T Function(Jalur) nilai,
    String Function(Jalur) teks, {
    String? Function(Jalur)? sub,
    bool terkecil = true,
    IconData? ikon,
  }) {
    final vals = jalur.map(nilai).toList();
    final best = terkecil ? vals.reduce((a, b) => a < b ? a : b) : vals.reduce((a, b) => a > b ? a : b);
    return [
      for (final j in jalur) (nilai: teks(j), sub: sub?.call(j), unggul: nilai(j) == best, warna: null, ikon: ikon),
    ];
  }

  @override
  Widget build(BuildContext context) {
    Color warnaKesulitan(String g) => switch (g) {
      'Ekstrem' => AppColors.red,
      'Sedang-Sulit' => AppColors.orangeInk,
      _ => AppColors.navy,
    };

    final rows = <(String, List<_Sel>, bool)>[
      ('Jarak Tempuh', _baris((j) => j.jarakKm, (j) => Fmt.desimal(j.jarakKm), sub: (_) => 'km'), false),
      ('Elevasi Naik', _baris((j) => j.elevasiNaik, (j) => '+${Fmt.ribuan(j.elevasiNaik)}', sub: (_) => 'm'), true),
      ('Estimasi Waktu Naik', _baris(_jamMin, (j) => j.waktu, sub: (_) => 'Jam'), false),
      (
        'Ketersediaan Sumber Air',
        _baris(
          (j) => j.jumlahSumberAir,
          (j) => '${j.jumlahSumberAir} Titik',
          terkecil: false,
          ikon: Symbols.water_drop,
        ),
        true,
      ),
      (
        'Tingkat Kemiringan',
        _baris((j) => j.kemiringan, (j) => '${j.kemiringan}°', sub: (j) => j.kemiringanLabel),
        false,
      ),
      (
        'Tingkat Kesulitan Teknis',
        [
          for (final j in jalur)
            (nilai: j.kesulitan, sub: j.grade, unggul: false, warna: warnaKesulitan(j.kesulitan), ikon: null),
        ],
        true,
      ),
      (
        'Batas Sinyal Seluler',
        [
          for (final j in jalur)
            (nilai: j.batasSinyal, sub: null, unggul: false, warna: null, ikon: Symbols.signal_cellular_alt),
        ],
        false,
      ),
    ];

    return AppCard(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 6),
      child: Column(
        children: [
          for (final (label, sel, abu) in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(label.toUpperCase(), style: AppTypography.labelSm),
                  ),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, s) in sel.indexed) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            child: _SelMatriks(sel: s, abu: abu),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SelMatriks extends StatelessWidget {
  const _SelMatriks({required this.sel, required this.abu});

  final _Sel sel;
  final bool abu;

  @override
  Widget build(BuildContext context) {
    final warna = sel.warna;
    final bg = sel.unggul
        ? AppColors.greenSoft
        : warna == AppColors.red
        ? AppColors.redSoft
        : abu
        ? AppColors.surfaceHigh
        : AppColors.white;
    final fg = sel.unggul ? AppColors.green : (warna ?? AppColors.ink);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.base),
        border: Border.all(color: sel.unggul ? AppColors.green.withValues(alpha: 0.4) : AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (sel.ikon != null) ...[Icon(sel.ikon, size: 14, color: fg), const SizedBox(width: 4)],
              Flexible(
                child: Text(
                  sel.nilai + (sel.unggul && sel.sub == null ? ' ★' : ''),
                  textAlign: TextAlign.center,
                  style:
                      (sel.ikon != null || warna != null
                              ? AppTypography.labelMd.copyWith(fontSize: 13, letterSpacing: 0)
                              : AppTypography.telemetrySm.copyWith(fontSize: 17))
                          .c(fg),
                ),
              ),
            ],
          ),
          if (sel.sub != null)
            Text(
              sel.sub! + (sel.unggul ? ' ★' : ''),
              textAlign: TextAlign.center,
              style: AppTypography.bodySm.copyWith(
                fontSize: 12,
                color: sel.unggul ? AppColors.green : (warna ?? AppColors.telemetryGray),
              ),
            ),
        ],
      ),
    );
  }
}

class _RekomendasiCard extends StatelessWidget {
  const _RekomendasiCard({required this.jalur, required this.onTap});

  final Jalur jalur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final warna = AppColors.trail(jalur.kode);
    final ikon = switch (jalur.kode) {
      'A' => Symbols.hiking,
      'B' => Symbols.photo_camera,
      _ => Symbols.sprint,
    };
    return AppCard.white(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(ikon, color: warna, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(jalur.rekomendasiProfil, style: AppTypography.titleMd)),
                    const SizedBox(width: 8),
                    TrailBadge(kode: jalur.kode, compact: true),
                  ],
                ),
                const SizedBox(height: 4),
                Text(jalur.rekomendasiDeskripsi, style: AppTypography.bodyMd.copyWith(height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
