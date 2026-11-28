import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/chips.dart';
import '../../../data/providers.dart';
import '../../../data/models/jalur.dart';
import '../../jalur/rencana_state.dart';
import '../map/mesin_peta.dart';
import '../map/satelit_offline.dart';
import '../map/penanda_peta.dart';
import '../peta_state.dart';

/// Layar 10 — Jenis & Lapisan Peta (bottom sheet dari layar 09).
Future<void> showJenisPetaSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const FractionallySizedBox(heightFactor: 0.9, child: JenisPetaSheet()),
  );
}

class JenisPetaSheet extends ConsumerStatefulWidget {
  const JenisPetaSheet({super.key});

  @override
  ConsumerState<JenisPetaSheet> createState() => _JenisPetaSheetState();
}

class _JenisPetaSheetState extends ConsumerState<JenisPetaSheet> {
  late LapisanPeta _l = ref.read(lapisanPetaProvider);

  void _pilihSatelit(JenisPeta j) {
    if (mapboxTersedia) {
      setState(() => _l = _l.copyWith(jenis: j));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Peta satelit & 3D belum aktif di versi ini.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final gunungId = ref.watch(gunungDiPetaProvider);
    final paket = gunungId == null ? null : ref.watch(paketSatelitProvider)[gunungId];
    final satelitSiap = paket?.siap ?? false;
    final satelitMb = paket?.mb ?? perkiraanSatelitMb;
    final tagSatelit = !mapboxTersedia
        ? const StatusChip(label: 'Tidak tersedia', tone: ChipTone.warning)
        : satelitSiap
        ? const StatusChip(label: 'Siap offline', tone: ChipTone.success)
        : const StatusChip(label: 'Butuh internet', tone: ChipTone.info);
    final terpakai = ref.watch(penyimpananTerpakaiProvider);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Jenis & Lapisan Peta', style: AppTypography.headlineSm.c(AppColors.ink)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Symbols.close, color: AppColors.inkVariant),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _Judul('Peta Utama (Base Layer)', 'Pilih satu'),
              const SizedBox(height: 10),
              _PilihanPeta(
                gambar: 'assets/images/thumb_topografi.jpg',
                judul: 'Peta Standar (Topografi)',
                isi:
                    'Topografi: garis kontur, bayangan bukit, jalur pendakian, sungai & desa. Offline setelah paket gunung diunduh.',
                ukuran: '± 10 MB',
                tag: const StatusChip(label: 'Siap offline', tone: ChipTone.success),
                terpilih: _l.jenis == JenisPeta.topografi,
                onTap: () => setState(() => _l = _l.copyWith(jenis: JenisPeta.topografi)),
              ),
              const SizedBox(height: 10),
              _PilihanPeta(
                gambar: 'assets/images/thumb_satelit.jpg',
                judul: 'Satelit',
                isi:
                    'Citra satelit dilihat dari atas, dengan jalan & label. Cocok untuk melihat tutupan hutan & jalan setapak.',
                ukuran: satelitSiap ? '± $satelitMb MB' : 'Online',
                tag: tagSatelit,
                terpilih: _l.jenis == JenisPeta.satelit,
                onTap: () => _pilihSatelit(JenisPeta.satelit),
              ),
              const SizedBox(height: 10),
              _PilihanPeta(
                gambar: 'assets/images/thumb_satelit.jpg',
                judul: '3D',
                isi: 'Citra satelit dengan gunung timbul 3D. Miringkan & putar peta dengan dua jari.',
                ukuran: satelitSiap ? '± $satelitMb MB' : 'Online',
                tag: tagSatelit,
                terpilih: _l.jenis == JenisPeta.tigaDimensi,
                onTap: () => _pilihSatelit(JenisPeta.tigaDimensi),
              ),
              if (mapboxTersedia && !satelitSiap) ...[
                const SizedBox(height: 8),
                Text(
                  'Satelit & 3D butuh internet. Unduh paket satelit di halaman Detail Gunung agar bisa dipakai tanpa sinyal.',
                  style: AppTypography.bodySm,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              _Judul('Lapisan Informasi Tambahan', '${_l.jumlahAktif} Aktif'),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: AppRadius.card,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _Lapisan(
                      Symbols.water_drop,
                      AppColors.navy,
                      'Sumber Mata Air Aktif',
                      'Tampilkan titik sumber air di sepanjang jalur',
                      _l.mataAir,
                      (v) => setState(() => _l = _l.copyWith(mataAir: v)),
                    ),
                    _Lapisan(
                      Symbols.alt_route,
                      AppColors.orangeInk,
                      'Jalur Alternatif',
                      'Tampilkan jalur lain di gunung ini (putus-putus)',
                      _l.jalurAlternatif,
                      (v) => setState(() => _l = _l.copyWith(jalurAlternatif: v)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _Judul('Legenda Ikon Peta', ''),
              const SizedBox(height: 10),
              const _Legenda(),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.card, borderRadius: AppRadius.card),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceHigh,
                        borderRadius: BorderRadius.circular(AppRadius.base),
                      ),
                      child: const Icon(Symbols.save, color: AppColors.ink, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Peta di perangkat', style: AppTypography.bodySm.c(AppColors.telemetryGray)),
                          Text('$terpakai MB', style: AppTypography.bodyMd.w(600).c(AppColors.ink)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 12),
            child: Column(
              children: [
                PrimaryButton(
                  label: 'Terapkan Tampilan',
                  onPressed: () {
                    ref.read(lapisanPetaProvider.notifier).terapkan(_l);
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.kiri, this.kanan);

  final String kiri;
  final String kanan;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(kiri, style: AppTypography.bodyMd.w(600).c(AppColors.telemetryGray))),
      Text(kanan, style: AppTypography.bodySm.c(AppColors.telemetryGray)),
    ],
  );
}

class _PilihanPeta extends StatelessWidget {
  const _PilihanPeta({
    required this.gambar,
    required this.judul,
    required this.isi,
    required this.ukuran,
    required this.tag,
    required this.terpilih,
    required this.onTap,
  });

  final String gambar;
  final String judul;
  final String isi;
  final String ukuran;
  final Widget tag;
  final bool terpilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: terpilih,
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.card,
          side: BorderSide(color: terpilih ? AppColors.navy : AppColors.border, width: terpilih ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.base),
                          child: Image.asset(gambar, width: 64, height: 64, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                judul,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyLg.w(600).c(AppColors.ink),
                              ),
                              const SizedBox(height: 2),
                              Text(isi, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTypography.bodySm),
                              const SizedBox(height: 6),
                              Wrap(spacing: 6, runSpacing: 4, children: [StatusChip(label: ukuran), tag]),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          terpilih ? Symbols.check_circle : Symbols.radio_button_unchecked,
                          color: terpilih ? AppColors.navy : AppColors.outlineVariant,
                          fill: terpilih ? 1 : 0,
                          size: 26,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Lapisan extends StatelessWidget {
  const _Lapisan(this.ikon, this.warna, this.judul, this.isi, this.nilai, this.onChanged);

  final IconData ikon;
  final Color warna;
  final String judul;
  final String isi;
  final bool nilai;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!nilai),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(ikon, color: warna, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(judul, style: AppTypography.titleMd.copyWith(fontSize: 15, color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text(isi, style: AppTypography.bodySm.copyWith(fontSize: 13)),
                  ],
                ),
              ),
              Switch(value: nilai, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

/// Arti setiap ikon penanda di peta: titik resmi jalur (bulat) & titik pribadi (pin).
class _Legenda extends StatelessWidget {
  const _Legenda();

  @override
  Widget build(BuildContext context) {
    final resmi = [
      gayaPos(JenisPos.basecamp, 'A'),
      gayaPos(JenisPos.pos, 'A'),
      gayaPos(JenisPos.sumberAir, 'A'),
      gayaPos(JenisPos.persimpangan, 'A'),
      gayaPos(JenisPos.titikTemu, 'A'),
      gayaPos(JenisPos.puncak, 'A'),
      gayaPos(JenisPos.camp, 'A'),
      gayaPos(JenisPos.shelter, 'A'),
      gayaPos(JenisPos.sinyal, 'A'),
      gayaPos(JenisPos.bahaya, 'A'),
      gayaPos(JenisPos.pemandangan, 'A'),
    ];
    final pribadi = [for (final k in KategoriTitik.values) gayaWaypoint(k.name)];
    Widget item(GayaPenanda g) => SizedBox(
      width: 150,
      child: Row(
        children: [
          SizedBox(width: 30, child: Center(child: IkonPenanda(g, d: 26))),
          const SizedBox(width: 8),
          Expanded(
            child: Text(g.label, style: AppTypography.bodySm.copyWith(color: AppColors.ink)),
          ),
        ],
      ),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Titik jalur', style: AppTypography.bodySm.w(600).c(AppColors.telemetryGray)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 10, children: [for (final g in resmi) item(g)]),
          const SizedBox(height: 6),
          Text(
            'Warna ikon pos mengikuti warna jalurnya (A navy, B ungu, C toska).',
            style: AppTypography.bodySm.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 14),
          Text('Titik yang kamu tandai', style: AppTypography.bodySm.w(600).c(AppColors.telemetryGray)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 10, children: [for (final g in pribadi) item(g)]),
        ],
      ),
    );
  }
}
