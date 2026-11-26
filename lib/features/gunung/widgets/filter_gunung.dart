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

/// Filter & urutan daftar gunung (selain kata kunci & pulau).
class FilterGunung {
  const FilterGunung({
    this.urut = UrutGunung.rekomendasi,
    this.dataJalur = DataJalurFilter.semua,
    this.tinggi = RentangTinggi.semua,
  });

  final UrutGunung urut;
  final DataJalurFilter dataJalur;
  final RentangTinggi tinggi;

  /// Jumlah pilihan yang berbeda dari bawaan (untuk lencana di tombol filter).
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
    UrutGunung.rekomendasi => d,
    UrutGunung.nama => [...d]..sort((a, b) => _tanpaAwalan(a.nama).compareTo(_tanpaAwalan(b.nama))),
    UrutGunung.tertinggi => [...d]..sort((a, b) => b.ketinggian.compareTo(a.ketinggian)),
    UrutGunung.terendah => [...d]..sort((a, b) => a.ketinggian.compareTo(b.ketinggian)),
  };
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

/// Lembar pengaturan filter.
Future<FilterGunung?> showFilterGunungSheet(BuildContext context, FilterGunung awal) {
  return showModalBottomSheet<FilterGunung>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _FilterSheet(awal: awal),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.awal});

  final FilterGunung awal;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late var _f = widget.awal;

  Widget _grup<T>(String judul, List<T> nilai, T dipilih, String Function(T) label, ValueChanged<T> pilih) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(judul.toUpperCase(), style: AppTypography.labelSm),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final v in nilai)
            ChoiceChip(label: Text(label(v)), selected: v == dipilih, onSelected: (_) => setState(() => pilih(v))),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Filter Gunung', style: AppTypography.headlineSm)),
                TextButton(onPressed: () => setState(() => _f = const FilterGunung()), child: const Text('Atur ulang')),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _grup(
              'Urutkan',
              UrutGunung.values,
              _f.urut,
              (v) => v.label,
              (v) => _f = FilterGunung(urut: v, dataJalur: _f.dataJalur, tinggi: _f.tinggi),
            ),
            _grup(
              'Data jalur',
              DataJalurFilter.values,
              _f.dataJalur,
              (v) => v.label,
              (v) => _f = FilterGunung(urut: _f.urut, dataJalur: v, tinggi: _f.tinggi),
            ),
            _grup(
              'Ketinggian puncak',
              RentangTinggi.values,
              _f.tinggi,
              (v) => v.label,
              (v) => _f = FilterGunung(urut: _f.urut, dataJalur: _f.dataJalur, tinggi: v),
            ),
            PrimaryButton(
              label: 'Terapkan Filter',
              leadingIcon: Symbols.check,
              onPressed: () => Navigator.pop(context, _f),
            ),
          ],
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
