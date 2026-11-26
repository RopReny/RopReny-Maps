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
import '../../../data/katalog/katalog.dart';
import '../../../data/models/gunung.dart';
import '../../../data/providers.dart';
import '../widgets/daftar_gunung_widgets.dart';
import '../widgets/filter_gunung.dart';

/// Layar 04 — Pilih Gunung: jelajahi gunung per pulau, cari, lalu buka detail / unduh peta.
class PilihGunungScreen extends ConsumerStatefulWidget {
  const PilihGunungScreen({super.key});

  @override
  ConsumerState<PilihGunungScreen> createState() => _PilihGunungScreenState();
}

class _PilihGunungScreenState extends ConsumerState<PilihGunungScreen> {
  String _pulau = 'Semua';
  String _cari = '';
  FilterGunung _filter = const FilterGunung();
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  bool _cocokSelainPulau(Gunung g) => cocokKataKunci(g, _cari) && _filter.cocok(g);

  Future<void> _bukaFilter() async {
    final f = await showFilterGunungSheet(context, _filter);
    if (f != null) setState(() => _filter = f);
  }

  void _cariOsm() {
    FocusScope.of(context).unfocus();
    if (_cari.trim().length >= 3) showCariOsmSheet(context, _cari.trim());
  }

  void _buka(Gunung g) => context.push(Routes.detailGunung(g.id));

  @override
  Widget build(BuildContext context) {
    final semua = ref.watch(daftarGunungProvider);
    final cocok = semua.where(_cocokSelainPulau).toList();
    final terfilter = _filter.urutkan([
      for (final g in cocok)
        if (_pulau == 'Semua' || g.pulau == _pulau) g,
    ]);
    final adaKata = _cari.trim().length >= 3;
    final menyaring = _cari.trim().isNotEmpty || _filter.jumlahAktif > 0;

    // Bagian atas (hanya saat menjelajah tanpa kata kunci/filter): jalur lengkap & siap offline.
    final jalurLengkap = menyaring ? const <Gunung>[] : terfilter.where((g) => g.adaDataJalur).toList();
    final siapOffline = menyaring
        ? const <Gunung>[]
        : terfilter.where((g) => g.siapOffline && !g.adaDataJalur).toList();
    final sisanya = terfilter.where((g) => !jalurLengkap.contains(g) && !siapOffline.contains(g)).toList();

    // Kelompokkan per pulau saat "Semua" & urutan rekomendasi.
    final perPulau = _pulau == 'Semua' && _filter.urut == UrutGunung.rekomendasi;
    final kelompok = <String, List<Gunung>>{};
    for (final g in sisanya) {
      kelompok.putIfAbsent(perPulau ? g.pulau : _pulau, () => []).add(g);
    }
    if (_filter.urut == UrutGunung.rekomendasi) {
      for (final d in kelompok.values) {
        d.sort((a, b) => a.nama.replaceFirst('Gunung ', '').compareTo(b.nama.replaceFirst('Gunung ', '')));
      }
    }
    final urutanPulau = [
      for (final p in Katalog.pulau.skip(1))
        if (kelompok.containsKey(p)) p,
      ...kelompok.keys.where((k) => !Katalog.pulau.contains(k)),
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: AppSpacing.page,
        title: Row(
          children: [
            const LogoRopReny(tinggi: 20),
            const SizedBox(width: 8),
            Text('RopReny Maps', style: AppTypography.headlineSm.copyWith(fontSize: 20)),
          ],
        ),
        actions: const [
          _PenyimpananPill(),
          SizedBox(width: AppSpacing.page),
        ],
        bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1)),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mau mendaki ke mana?', style: AppTypography.headlineLg.copyWith(fontSize: 28)),
                  const SizedBox(height: 4),
                  Text(
                    '${semua.length} gunung di ${semua.map((g) => g.pulau).toSet().length} pulau · '
                    '${semua.where((g) => g.adaDataJalur).length} dengan jalur lengkap',
                    style: AppTypography.bodyMd.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _KolomCari(
                    ctrl: _ctrl,
                    jumlahFilter: _filter.jumlahAktif,
                    onUbah: (v) => setState(() => _cari = v),
                    onHapus: () => setState(() {
                      _ctrl.clear();
                      _cari = '';
                    }),
                    onFilter: _bukaFilter,
                    onCari: () {
                      if (terfilter.isEmpty) _cariOsm();
                    },
                  ),
                ],
              ),
            ),
          ),
          // Chip pulau dengan jumlah gunung (mengikuti kata kunci & filter).
          SliverToBoxAdapter(
            child: SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 8),
                itemCount: Katalog.pulau.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final p = Katalog.pulau[i];
                  final n = p == 'Semua' ? cocok.length : cocok.where((g) => g.pulau == p).length;
                  return _ChipPulau(label: p, jumlah: n, aktif: p == _pulau, onTap: () => setState(() => _pulau = p));
                },
              ),
            ),
          ),
          if (menyaring || _pulau != 'Semua')
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 4, AppSpacing.page, 0),
                child: Text(
                  terfilter.isEmpty
                      ? 'Tidak ada gunung di daftar yang cocok.'
                      : '${terfilter.length} gunung cocok${_filter.urut == UrutGunung.rekomendasi ? '' : ' · urut ${_filter.urut.label.toLowerCase()}'}',
                  style: AppTypography.labelMd.copyWith(color: AppColors.inkVariant, letterSpacing: 0),
                ),
              ),
            ),
          if (adaKata)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 0),
                child: _KartuCariOsm(kata: _cari.trim(), menonjol: terfilter.isEmpty, onTap: _cariOsm),
              ),
            ),
          if (jalurLengkap.isNotEmpty) ...[
            const SliverToBoxAdapter(
              child: _JudulBagian(
                ikon: Symbols.verified,
                judul: 'Jalur Lengkap',
                isi: 'Navigasi pos, peringatan keluar jalur & cuaca per zona',
              ),
            ),
            SliverList.separated(
              itemCount: jalurLengkap.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => Padding(
                padding: AppSpacing.pagePadding,
                child: KartuJalurLengkap(gunung: jalurLengkap[i], onTap: () => _buka(jalurLengkap[i])),
              ),
            ),
          ],
          if (siapOffline.isNotEmpty) ...[
            const SliverToBoxAdapter(
              child: _JudulBagian(
                ikon: Symbols.offline_pin,
                judul: 'Siap Offline',
                isi: 'Peta sudah tersimpan di perangkat',
              ),
            ),
            SliverList.separated(
              itemCount: siapOffline.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) => Padding(
                padding: AppSpacing.pagePadding,
                child: BarisGunung(gunung: siapOffline[i], onTap: () => _buka(siapOffline[i])),
              ),
            ),
          ],
          for (final p in urutanPulau) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: AppSpacing.pagePadding,
                child: JudulPulau(pulau: perPulau ? p : 'Hasil', jumlah: kelompok[p]!.length),
              ),
            ),
            SliverList.separated(
              itemCount: kelompok[p]!.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) => Padding(
                padding: AppSpacing.pagePadding,
                child: BarisGunung(gunung: kelompok[p]![i], onTap: () => _buka(kelompok[p]![i])),
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xl),
              child: Text(
                'Unduh paket peta selagi ada WiFi atau sinyal, sebelum keluar dari jangkauan seluler basecamp. '
                'Gunung tak ada di daftar? Ketik namanya untuk mencari di OpenStreetMap.\n'
                'Data gunung © kontributor OpenStreetMap.',
                style: AppTypography.bodySm.copyWith(height: 1.5),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KolomCari extends StatelessWidget {
  const _KolomCari({
    required this.ctrl,
    required this.jumlahFilter,
    required this.onUbah,
    required this.onHapus,
    required this.onFilter,
    required this.onCari,
  });

  final TextEditingController ctrl;
  final int jumlahFilter;
  final ValueChanged<String> onUbah;
  final VoidCallback onHapus;
  final VoidCallback onFilter;
  final VoidCallback onCari;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      onChanged: onUbah,
      onSubmitted: (_) => onCari(),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari gunung, kabupaten, atau provinsi...',
        fillColor: AppColors.card,
        prefixIcon: const Icon(Symbols.search, color: AppColors.inkVariant),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ctrl.text.isNotEmpty)
              IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Symbols.close, color: AppColors.inkVariant),
                onPressed: onHapus,
              ),
            IconButton(
              tooltip: 'Filter',
              onPressed: onFilter,
              icon: Badge(
                isLabelVisible: jumlahFilter > 0,
                label: Text('$jumlahFilter'),
                backgroundColor: AppColors.orange,
                child: Icon(Symbols.tune, color: jumlahFilter > 0 ? AppColors.navy : AppColors.inkVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chip pulau: nama + jumlah gunung.
class _ChipPulau extends StatelessWidget {
  const _ChipPulau({required this.label, required this.jumlah, required this.aktif, required this.onTap});

  final String label;
  final int jumlah;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: aktif ? AppColors.navy : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.pill,
        side: BorderSide(color: aktif ? AppColors.navy : AppColors.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 8, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTypography.labelMd.copyWith(
                  fontSize: 14,
                  letterSpacing: 0,
                  color: aktif ? AppColors.white : AppColors.ink,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: aktif ? AppColors.white.withValues(alpha: 0.2) : AppColors.surfaceHigh,
                  borderRadius: AppRadius.pill,
                ),
                child: Text(
                  '$jumlah',
                  style: AppTypography.labelMd.copyWith(
                    fontSize: 12,
                    letterSpacing: 0,
                    color: aktif ? AppColors.white : AppColors.inkVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JudulBagian extends StatelessWidget {
  const _JudulBagian({required this.ikon, required this.judul, required this.isi});

  final IconData ikon;
  final String judul;
  final String isi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, 10),
      child: Row(
        children: [
          Icon(ikon, color: AppColors.navy, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: AppTypography.headlineSm),
                Text(isi, style: AppTypography.bodySm),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuCariOsm extends StatelessWidget {
  const _KartuCariOsm({required this.kata, required this.menonjol, required this.onTap});

  final String kata;
  final bool menonjol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: menonjol ? AppColors.orangeSoft.withValues(alpha: 0.6) : AppColors.card,
      borderRadius: AppRadius.card,
      child: ListTile(
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
        leading: const Icon(Symbols.travel_explore, color: AppColors.navy),
        title: Text(
          menonjol ? 'Cari "$kata" di seluruh Indonesia' : 'Gunung lain tidak ada di daftar?',
          style: AppTypography.titleMd.copyWith(fontSize: 15),
        ),
        subtitle: Text(
          'Cari di OpenStreetMap (perlu internet) lalu tambahkan peta dasarnya.',
          style: AppTypography.bodySm,
        ),
        trailing: const Icon(Symbols.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// Pil penyimpanan ringkas di header: ruang yang dipakai paket peta offline.
class _PenyimpananPill extends ConsumerWidget {
  const _PenyimpananPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpakai = ref.watch(penyimpananTerpakaiProvider);
    final total = ref.watch(totalPenyimpananMbProvider);
    return Tooltip(
      message: 'Penyimpanan peta offline: $terpakai MB dari ${total ~/ 1024} GB',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: const BoxDecoration(color: AppColors.surfaceHigh, borderRadius: AppRadius.pill),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Symbols.sd_storage, size: 16, color: AppColors.inkVariant),
            const SizedBox(width: 4),
            Text(
              '${Fmt.desimal(terpakai.toDouble(), 0)} MB',
              style: AppTypography.labelMd.copyWith(color: AppColors.inkVariant, letterSpacing: 0),
            ),
          ],
        ),
      ),
    );
  }
}
