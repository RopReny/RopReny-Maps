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
import '../../../data/models/gunung.dart';
import '../../../data/providers.dart';
import '../../jalur/rencana_state.dart';
import '../widgets/daftar_gunung_widgets.dart';
import '../widgets/filter_gunung.dart';
import '../../../core/widgets/tarik_segarkan.dart';
import '../../../features/segarkan_data.dart';

/// Layar 04 — Pilih Gunung: jelajahi gunung per pulau, cari, lalu buka detail / unduh peta.
class PilihGunungScreen extends ConsumerStatefulWidget {
  const PilihGunungScreen({super.key});

  @override
  ConsumerState<PilihGunungScreen> createState() => _PilihGunungScreenState();
}

class _PilihGunungScreenState extends ConsumerState<PilihGunungScreen> {
  FilterGunung? _filterDipilih;
  String _cari = '';
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  /// Pulau awal: pulau gunung yang sedang direncanakan, lalu pulau gunung berjalur lengkap.
  FilterGunung get _filter {
    if (_filterDipilih != null) return _filterDipilih!;
    final semua = ref.read(daftarGunungProvider);
    final rencana = ref.read(rencanaProvider);
    final awal =
        (rencana == null ? null : ref.read(gunungProvider(rencana.gunungId)))?.pulau ??
        semua.where((g) => g.adaDataJalur).firstOrNull?.pulau ??
        pulauTersedia(semua).first;
    return FilterGunung(pulau: awal);
  }

  Future<void> _bukaFilter() async {
    final h = await showFilterGunungSheet(context, _filter);
    if (h == null || !mounted) return;
    if (h.filter != null) setState(() => _filterDipilih = h.filter);
    if (h.bukaGunungId != null) context.push(Routes.detailGunung(h.bukaGunungId!));
  }

  void _cariOsm() {
    FocusScope.of(context).unfocus();
    if (_cari.trim().length >= 3) showCariOsmSheet(context, _cari.trim());
  }

  void _buka(Gunung g) => context.push(Routes.detailGunung(g.id));

  @override
  Widget build(BuildContext context) {
    final semua = ref.watch(daftarGunungProvider);
    final f = _filter;
    final mencari = _cari.trim().isNotEmpty;
    final adaKata = _cari.trim().length >= 3;

    // Saat mencari: semua pulau. Selain itu: hanya pulau yang dipilih di filter.
    final hasil = f.urutkan([
      for (final g in semua)
        if ((mencari || g.pulau == f.pulau) && cocokKataKunci(g, _cari) && f.cocok(g)) g,
    ]);
    final jalurLengkap = !mencari && f.urut == UrutGunung.rekomendasi
        ? hasil.where((g) => g.adaDataJalur).toList()
        : const <Gunung>[];
    final sisanya = hasil.where((g) => !jalurLengkap.contains(g)).toList();

    // Hasil pencarian dikelompokkan per pulau; daftar pulau terpilih satu kelompok saja.
    final kelompok = <String, List<Gunung>>{};
    for (final g in sisanya) {
      kelompok.putIfAbsent(mencari ? g.pulau : f.pulau, () => []).add(g);
    }
    final urutanKelompok = [
      for (final p in pulauTersedia(semua))
        if (kelompok.containsKey(p)) p,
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
      body: TarikSegarkan(
        onRefresh: () => segarkanData(ref),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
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
                      '${semua.length} gunung di ${pulauTersedia(semua).length} pulau · '
                      '${semua.where((g) => g.adaDataJalur).length} dengan jalur lengkap',
                      style: AppTypography.bodyMd.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: _KolomCari(
                            ctrl: _ctrl,
                            onUbah: (v) => setState(() => _cari = v),
                            onHapus: () => setState(() {
                              _ctrl.clear();
                              _cari = '';
                            }),
                            onCari: () {
                              if (hasil.isEmpty) _cariOsm();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        _TombolPulau(pulau: f.pulau, jumlahFilter: f.jumlahAktif, onTap: _bukaFilter),
                      ],
                    ),
                    if (mencari || f.jumlahAktif > 0) ...[
                      const SizedBox(height: 10),
                      Text(
                        mencari
                            ? (hasil.isEmpty
                                  ? 'Tidak ada gunung di daftar yang cocok.'
                                  : '${hasil.length} gunung cocok di semua pulau')
                            : '${hasil.length} gunung cocok'
                                  '${f.urut == UrutGunung.rekomendasi ? '' : ' · urut ${f.urut.label.toLowerCase()}'}',
                        style: AppTypography.labelMd.copyWith(color: AppColors.inkVariant, letterSpacing: 0),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (adaKata)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.page, 10, AppSpacing.page, 0),
                  child: _KartuCariOsm(kata: _cari.trim(), menonjol: hasil.isEmpty, onTap: _cariOsm),
                ),
              ),
            if (!mencari && hasil.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xl, AppSpacing.page, 0),
                  child: Text(
                    'Tidak ada gunung di ${f.pulau} yang cocok dengan filter.',
                    style: AppTypography.bodyMd,
                    textAlign: TextAlign.center,
                  ),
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
            for (final p in urutanKelompok) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: AppSpacing.pagePadding,
                  child: JudulPulau(
                    pulau: mencari ? p : (jalurLengkap.isEmpty ? 'Gunung di $p' : 'Gunung lain di $p'),
                    jumlah: kelompok[p]!.length,
                  ),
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
      ),
    );
  }
}

/// Satu-satunya kontrol filter: menampilkan pulau aktif; ketuk untuk membuka lembar filter.
class _TombolPulau extends StatelessWidget {
  const _TombolPulau({required this.pulau, required this.jumlahFilter, required this.onTap});

  final String pulau;
  final int jumlahFilter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Filter',
      child: Material(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Badge(
                    isLabelVisible: jumlahFilter > 0,
                    label: Text('$jumlahFilter'),
                    backgroundColor: AppColors.orange,
                    child: const Icon(Symbols.tune, color: AppColors.white, size: 20),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 110),
                    child: Text(
                      pulau,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(fontSize: 14, letterSpacing: 0, color: AppColors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KolomCari extends StatelessWidget {
  const _KolomCari({required this.ctrl, required this.onUbah, required this.onHapus, required this.onCari});

  final TextEditingController ctrl;
  final ValueChanged<String> onUbah;
  final VoidCallback onHapus;
  final VoidCallback onCari;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      onChanged: onUbah,
      onSubmitted: (_) => onCari(),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari gunung...',
        fillColor: AppColors.card,
        prefixIcon: const Icon(Symbols.search, color: AppColors.inkVariant),
        suffixIcon: ctrl.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Symbols.close, color: AppColors.inkVariant),
                onPressed: onHapus,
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
