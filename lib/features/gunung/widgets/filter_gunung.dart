import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../data/katalog/katalog.dart';
import '../../../data/models/gunung.dart';
import '../../../data/providers.dart';
import '../cari_gunung_service.dart';

enum UrutGunung {
  rekomendasi('Rekomendasi'),
  nama('Nama A–Z'),
  tertinggi('Tertinggi'),
  terendah('Terendah');

  const UrutGunung(this.label);

  final String label;
}

enum DataJalurFilter {
  semua('Semua'),
  ada('Ada data jalur'),
  dasar('Peta dasar saja');

  const DataJalurFilter(this.label);

  final String label;
}

enum RentangTinggi {
  semua('Semua', 0, 99999),
  rendah('< 2.500 m', 0, 2499),
  sedang('2.500–3.000 m', 2500, 3000),
  tinggi('> 3.000 m', 3001, 99999);

  const RentangTinggi(this.label, this.min, this.maks);

  final String label;
  final int min;
  final int maks;
}

/// Filter daftar gunung (selain kata kunci). [pulau] menentukan gunung yang ditampilkan.
class FilterGunung {
  const FilterGunung({
    required this.pulau,
    this.urut = UrutGunung.rekomendasi,
    this.dataJalur = DataJalurFilter.semua,
    this.tinggi = RentangTinggi.semua,
  });

  final String pulau;
  final UrutGunung urut;
  final DataJalurFilter dataJalur;
  final RentangTinggi tinggi;

  FilterGunung salin({String? pulau, UrutGunung? urut, DataJalurFilter? dataJalur, RentangTinggi? tinggi}) =>
      FilterGunung(
        pulau: pulau ?? this.pulau,
        urut: urut ?? this.urut,
        dataJalur: dataJalur ?? this.dataJalur,
        tinggi: tinggi ?? this.tinggi,
      );

  /// Jumlah pilihan selain pulau yang berbeda dari bawaan (untuk lencana di tombol filter).
  int get jumlahAktif =>
      (urut != UrutGunung.rekomendasi ? 1 : 0) +
      (dataJalur != DataJalurFilter.semua ? 1 : 0) +
      (tinggi != RentangTinggi.semua ? 1 : 0);

  bool cocok(Gunung g) =>
      g.ketinggian >= tinggi.min &&
      g.ketinggian <= tinggi.maks &&
      switch (dataJalur) {
        DataJalurFilter.semua => true,
        DataJalurFilter.ada => g.adaDataJalur,
        DataJalurFilter.dasar => !g.adaDataJalur,
      };

  List<Gunung> urutkan(List<Gunung> d) => switch (urut) {
    UrutGunung.rekomendasi => [...d]..sort(urutanRekomendasi),
    UrutGunung.nama => [...d]..sort((a, b) => _tanpaAwalan(a.nama).compareTo(_tanpaAwalan(b.nama))),
    UrutGunung.tertinggi => [...d]..sort((a, b) => b.ketinggian.compareTo(a.ketinggian)),
    UrutGunung.terendah => [...d]..sort((a, b) => a.ketinggian.compareTo(b.ketinggian)),
  };
}

/// Rekomendasi: jalur lengkap dulu, lalu yang siap offline, lalu abjad.
int urutanRekomendasi(Gunung a, Gunung b) {
  int skor(Gunung g) => (g.adaDataJalur ? 0 : 2) + (g.siapOffline ? 0 : 1);
  final s = skor(a).compareTo(skor(b));
  return s != 0 ? s : _tanpaAwalan(a.nama).compareTo(_tanpaAwalan(b.nama));
}

/// "Gunung Rinjani" → "rinjani" agar pencarian & urutan tidak terganggu awalan.
String _tanpaAwalan(String s) =>
    s.toLowerCase().replaceFirst(RegExp(r'^(gunung|gn\.?|g\.|bukit|puncak)\s+'), '').trim();

/// Pencocokan kata kunci: nama (dengan/tanpa "Gunung"/"Gn."), provinsi, kabupaten, pulau.
bool cocokKataKunci(Gunung g, String kata) {
  final q = _tanpaAwalan(kata.trim());
  if (q.isEmpty) return true;
  return [
    _tanpaAwalan(g.nama),
    g.nama.toLowerCase(),
    g.provinsi.toLowerCase(),
    g.wilayah.toLowerCase(),
    g.pulau.toLowerCase(),
  ].any((t) => t.contains(q));
}

/// Pulau yang punya gunung di daftar, sesuai urutan katalog.
List<String> pulauTersedia(List<Gunung> semua) => [
  for (final p in Katalog.pulau)
    if (semua.any((g) => g.pulau == p)) p,
  ...{for (final g in semua) g.pulau}.where((p) => !Katalog.pulau.contains(p)),
];

/// Hasil lembar filter: filter baru, atau gunung yang langsung diketuk.
typedef HasilFilterGunung = ({FilterGunung? filter, String? bukaGunungId});

/// Lembar filter bergaya pengaturan: pulau (dengan gunung-gunungnya), urutan, data jalur, ketinggian.
Future<HasilFilterGunung?> showFilterGunungSheet(BuildContext context, FilterGunung awal) {
  return showModalBottomSheet<HasilFilterGunung>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => FractionallySizedBox(heightFactor: 0.9, child: _FilterSheet(awal: awal)),
  );
}

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet({required this.awal});

  final FilterGunung awal;

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late var _f = widget.awal;

  void _atur(FilterGunung f) => setState(() => _f = f);

  @override
  Widget build(BuildContext context) {
    final semua = ref.watch(daftarGunungProvider);
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, 8, 0),
            child: Row(
              children: [
                Expanded(child: Text('Filter Gunung', style: AppTypography.headlineSm)),
                TextButton(
                  onPressed: () => _atur(FilterGunung(pulau: _f.pulau)),
                  child: const Text('Atur ulang'),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
              children: [
                const _LabelGrup('Pulau', keterangan: 'Ketuk nama gunung untuk langsung membukanya'),
                _GrupSetelan(
                  children: [
                    for (final p in pulauTersedia(semua))
                      _BarisPulau(
                        pulau: p,
                        gunung: [...semua.where((g) => g.pulau == p)]..sort(urutanRekomendasi),
                        dipilih: p == _f.pulau,
                        onPilih: () => _atur(_f.salin(pulau: p)),
                        onBukaGunung: (g) => Navigator.pop(context, (filter: _f, bukaGunungId: g.id)),
                      ),
                  ],
                ),
                const _LabelGrup('Urutkan'),
                _GrupSetelan(
                  children: [
                    for (final v in UrutGunung.values)
                      _BarisPilihan(
                        label: v.label,
                        dipilih: v == _f.urut,
                        onTap: () => _atur(_f.salin(urut: v)),
                      ),
                  ],
                ),
                const _LabelGrup('Data jalur'),
                _GrupSetelan(
                  children: [
                    for (final v in DataJalurFilter.values)
                      _BarisPilihan(
                        label: v.label,
                        dipilih: v == _f.dataJalur,
                        onTap: () => _atur(_f.salin(dataJalur: v)),
                      ),
                  ],
                ),
                const _LabelGrup('Ketinggian puncak'),
                _GrupSetelan(
                  children: [
                    for (final v in RentangTinggi.values)
                      _BarisPilihan(
                        label: v.label,
                        dipilih: v == _f.tinggi,
                        onTap: () => _atur(_f.salin(tinggi: v)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, AppSpacing.md),
            child: PrimaryButton(
              label: 'Terapkan Filter',
              leadingIcon: Symbols.check,
              onPressed: () => Navigator.pop(context, (filter: _f, bukaGunungId: null)),
            ),
          ),
        ],
      ),
    );
  }
}

class _LabelGrup extends StatelessWidget {
  const _LabelGrup(this.teks, {this.keterangan});

  final String teks;
  final String? keterangan;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, AppSpacing.md, 4, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(teks.toUpperCase(), style: AppTypography.labelSm),
        if (keterangan != null) Text(keterangan!, style: AppTypography.bodySm),
      ],
    ),
  );
}

/// Kotak berisi baris-baris pengaturan dengan garis pemisah.
class _GrupSetelan extends StatelessWidget {
  const _GrupSetelan({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const Divider(height: 1, indent: 16), children[i]],
        ],
      ),
    );
  }
}

/// Satu pilihan bergaya pengaturan: label + tanda centang saat dipilih.
class _BarisPilihan extends StatelessWidget {
  const _BarisPilihan({required this.label, required this.dipilih, required this.onTap});

  final String label;
  final bool dipilih;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: dipilih,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: Text(label, style: AppTypography.bodyLg.c(AppColors.ink).w(dipilih ? 600 : 400))),
                if (dipilih) const Icon(Symbols.check, color: AppColors.orange, weight: 700),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris pulau: radio + nama + jumlah. Pulau yang dipilih membuka daftar gunungnya di bawah.
class _BarisPulau extends StatelessWidget {
  const _BarisPulau({
    required this.pulau,
    required this.gunung,
    required this.dipilih,
    required this.onPilih,
    required this.onBukaGunung,
  });

  final String pulau;
  final List<Gunung> gunung;
  final bool dipilih;
  final VoidCallback onPilih;
  final ValueChanged<Gunung> onBukaGunung;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          selected: dipilih,
          button: true,
          child: InkWell(
            onTap: onPilih,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Icon(
                      dipilih ? Symbols.radio_button_checked : Symbols.radio_button_unchecked,
                      color: dipilih ? AppColors.orange : AppColors.inkVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(pulau, style: AppTypography.titleMd.w(dipilih ? 700 : 500))),
                    Text('${gunung.length} gunung', style: AppTypography.bodySm),
                    const SizedBox(width: 4),
                    Icon(dipilih ? Symbols.expand_less : Symbols.expand_more, color: AppColors.inkVariant, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: !dipilih
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final g in gunung) _PilGunung(gunung: g, onTap: () => onBukaGunung(g))],
                  ),
                ),
        ),
      ],
    );
  }
}

/// Pil nama gunung di bawah pulau; ketuk untuk langsung membuka detailnya.
class _PilGunung extends StatelessWidget {
  const _PilGunung({required this.gunung, required this.onTap});

  final Gunung gunung;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lengkap = gunung.adaDataJalur;
    return Semantics(
      button: true,
      label: lengkap ? '${gunung.nama}, jalur lengkap' : gunung.nama,
      excludeSemantics: true,
      child: Material(
        color: lengkap ? AppColors.green.withValues(alpha: 0.1) : AppColors.card,
        shape: StadiumBorder(
          side: BorderSide(color: lengkap ? AppColors.green.withValues(alpha: 0.5) : AppColors.border),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (lengkap) ...[
                    const Icon(Symbols.route, size: 16, color: AppColors.green),
                    const SizedBox(width: 4),
                  ] else if (gunung.siapOffline) ...[
                    const Icon(Symbols.offline_pin, size: 16, color: AppColors.navy, fill: 1),
                    const SizedBox(width: 4),
                  ],
                  Text(gunung.nama, style: AppTypography.bodyMd.c(AppColors.ink).w(500)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lembar hasil pencarian OpenStreetMap untuk gunung di luar katalog.
Future<void> showCariOsmSheet(BuildContext context, String kata) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => FractionallySizedBox(
      heightFactor: 0.8,
      child: _CariOsm(kata: kata, konteksInduk: context),
    ),
  );
}

class _CariOsm extends ConsumerStatefulWidget {
  const _CariOsm({required this.kata, required this.konteksInduk});

  final String kata;
  final BuildContext konteksInduk;

  @override
  ConsumerState<_CariOsm> createState() => _CariOsmState();
}

class _CariOsmState extends ConsumerState<_CariOsm> {
  late final Future<List<HasilCariGunung>> _hasil = ref.read(cariGunungServiceProvider).cari(widget.kata);
  String? _menambah;

  Future<void> _tambah(HasilCariGunung h) async {
    setState(() => _menambah = h.osmId);
    final tinggi = h.ketinggian ?? await ref.read(cariGunungServiceProvider).ketinggian(h.pusat) ?? 0;
    final g = h.keGunung(ketinggian: tinggi);
    ref.read(daftarGunungProvider.notifier).tambahKustom(g);
    if (!mounted) return;
    Navigator.pop(context);
    if (widget.konteksInduk.mounted) widget.konteksInduk.push(Routes.detailGunung(g.id));
  }

  @override
  Widget build(BuildContext context) {
    final sudahAda = {for (final g in ref.watch(daftarGunungProvider)) g.id};
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hasil OpenStreetMap: "${widget.kata}"', style: AppTypography.headlineSm),
          const SizedBox(height: 4),
          Text(
            'Gunung di luar katalog hanya mendapat peta dasar (bisa diunduh offline) — belum ada data jalur, '
            'pos, & peringatan keluar jalur. Kamu bisa mengimpor GPX jalurnya nanti.',
            style: AppTypography.bodySm,
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: FutureBuilder<List<HasilCariGunung>>(
              future: _hasil,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: Text(
                      'Pencarian gagal. Pastikan ada koneksi internet lalu coba lagi.',
                      style: AppTypography.bodyMd,
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                final hasil = snap.data!;
                if (hasil.isEmpty) {
                  return Center(
                    child: Text(
                      'Tidak ada gunung bernama "${widget.kata}" di Indonesia pada OpenStreetMap.',
                      style: AppTypography.bodyMd,
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: hasil.length + 1,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    if (i == hasil.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text('Data © kontributor OpenStreetMap', style: AppTypography.bodySm),
                      );
                    }
                    final h = hasil[i];
                    final ada = sudahAda.contains('osm-${h.osmId}');
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Symbols.landscape, color: AppColors.navy),
                      title: Text(h.nama, style: AppTypography.titleMd),
                      subtitle: Text(
                        [
                          if (h.ketinggian != null) Fmt.mdpl(h.ketinggian!),
                          if (h.wilayah != '-') h.wilayah,
                          h.provinsi,
                        ].join(' · '),
                        style: AppTypography.bodySm,
                      ),
                      trailing: _menambah == h.osmId
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                          : FilledButton.tonal(
                              onPressed: ada || _menambah != null ? null : () => _tambah(h),
                              child: Text(ada ? 'Sudah ada' : 'Tambah'),
                            ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
