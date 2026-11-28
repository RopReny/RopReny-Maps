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
import '../../../core/widgets/daftar_grup.dart';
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

  /// Pulau awal: pulau gunung yang sedang direncanakan, lalu pulau pertama di katalog.
  FilterGunung get _filter {
    if (_filterDipilih != null) return _filterDipilih!;
    final semua = ref.read(daftarGunungProvider);
    final rencana = ref.read(rencanaProvider);
    final awal =
        (rencana == null ? null : ref.read(gunungProvider(rencana.gunungId)))?.pulau ??
        semua.firstOrNull?.pulau ??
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
    // Hasil pencarian dikelompokkan per pulau; daftar pulau terpilih satu kelompok saja.
    final kelompok = <String, List<Gunung>>{};
    for (final g in hasil) {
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
            Text('RopReny Maps', style: AppTypography.headlineSm.copyWith(fontSize: 20, color: AppColors.ink)),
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
                    Text('Mau mendaki ke mana?', style: AppTypography.headlineMd.c(AppColors.ink)),
                    const SizedBox(height: 4),
                    Text(
                      '${semua.length} gunung di ${pulauTersedia(semua).length} pulau',
                      style: AppTypography.bodyMd.c(AppColors.telemetryGray),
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
                        style: AppTypography.bodyMd.c(AppColors.telemetryGray),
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
            for (final p in urutanKelompok) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: AppSpacing.pagePadding,
                  child: JudulPulau(
                    pulau: mencari ? p : 'Gunung di $p',
                    jumlah: kelompok[p]!.length,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: AppSpacing.pagePadding,
                  child: GrupDaftar(
                    children: [for (final g in kelompok[p]!) BarisGunung(gunung: g, onTap: () => _buka(g))],
                  ),
                ),
              ),
            ],
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.xl),
                child: Text(
                  'Unduh peta selagi ada sinyal di basecamp. Gunung tidak ada di daftar? '
                  'Ketik namanya untuk mencari di OpenStreetMap.\nData gunung © kontributor OpenStreetMap.',
                  style: AppTypography.bodySm.copyWith(height: 1.5, color: AppColors.telemetryGray),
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
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.button,
          side: BorderSide(color: jumlahFilter > 0 ? AppColors.navy : AppColors.border),
        ),
        child: InkWell(
          customBorder: const RoundedRectangleBorder(borderRadius: AppRadius.button),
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
                    child: const Icon(Symbols.tune, color: AppColors.navy, size: 20),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 110),
                    child: Text(
                      pulau,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodyMd.w(600).c(AppColors.navy),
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
        hintText: 'Cari gunung',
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

class _KartuCariOsm extends StatelessWidget {
  const _KartuCariOsm({required this.kata, required this.menonjol, required this.onTap});

  final String kata;
  final bool menonjol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GrupDaftar(
      children: [
        BarisDaftar(
          judul: menonjol ? 'Cari "$kata" di seluruh Indonesia' : 'Gunung lain tidak ada di daftar?',
          isi: 'Cari di OpenStreetMap (perlu internet) lalu tambahkan peta dasarnya.',
          warnaJudul: AppColors.navy,
          panah: true,
          onTap: onTap,
        ),
      ],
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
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
