import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/geo/geo.dart';
import '../../../core/gpx/gpx.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_bars.dart';
import '../../../core/widgets/buttons.dart';
import '../../../data/jalur_pengguna.dart';
import '../../../data/models/gunung.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../../gunung/cari_gunung_service.dart';
import '../tambah_jalur.dart';
import '../widgets/dialog_titik.dart';
import '../widgets/gambar_jalur_map.dart';

/// Gambar jalur sendiri di peta: ketuk titik demi titik dari bawah ke puncak, tandai pos, lalu simpan.
/// Mengembalikan id jalur baru lewat `context.pop`.
class GambarJalurScreen extends ConsumerStatefulWidget {
  const GambarJalurScreen({super.key, required this.gunungId});

  final String gunungId;

  @override
  ConsumerState<GambarJalurScreen> createState() => _GambarJalurScreenState();
}

class _GambarJalurScreenState extends ConsumerState<GambarJalurScreen> {
  final _garis = <LatLon>[];
  final _pos = <PosBaru>[];

  /// Urutan aksi untuk tombol Urungkan: true = titik garis, false = pos.
  final _riwayat = <bool>[];
  bool _memproses = false;

  void _ketuk(LatLon p) {
    HapticFeedback.selectionClick();
    setState(() {
      _garis.add(p);
      _riwayat.add(true);
    });
  }

  Future<void> _tandaiPos(LatLon p) async {
    final hasil = await showDialogTitik(
      context,
      titik: p,
      nomorPos: _pos.where((x) => x.jenis == JenisPos.pos).length + 1,
    );
    if (hasil == null) return;
    setState(() {
      _pos.add(hasil);
      _riwayat.add(false);
    });
  }

  void _urungkan() {
    if (_riwayat.isEmpty) return;
    setState(() => _riwayat.removeLast() ? _garis.removeLast() : _pos.removeLast());
  }

  void _hapusSemua() => setState(() {
    _garis.clear();
    _pos.clear();
    _riwayat.clear();
  });

  /// Titik tiap ±30 m di sepanjang garis (untuk mengambil ketinggian & profil elevasi).
  List<LatLon> _rapatkan() {
    final panjang = Geo.panjang(_garis);
    final n = (panjang / 30).ceil().clamp(1, 1000);
    return [for (var i = 0; i <= n; i++) Geo.titikPada(_garis, panjang * i / n)];
  }

  Future<void> _lanjut(Gunung gunung) async {
    setState(() => _memproses = true);
    final rapat = _rapatkan();
    // Ketinggian dari Open-Meteo bila ada internet; tanpa internet jalur tetap tersimpan tanpa elevasi.
    final ele = await ref.read(cariGunungServiceProvider).ketinggianBanyak(rapat);
    if (!mounted) return;
    setState(() => _memproses = false);
    final draf = DrafJalur.dari(
      titik: [for (var i = 0; i < rapat.length; i++) TitikGpx(rapat[i], elevasi: ele?[i])],
      posDipilih: _pos,
      gunung: gunung,
    );
    final id = await showSimpanJalurSheet(
      context,
      gunung: gunung,
      draf: draf,
      namaAwal: gunung.nama.replaceFirst('Gunung ', ''),
      asal: 'gambar di peta',
    );
    if (id != null && mounted) context.pop(id);
  }

  @override
  Widget build(BuildContext context) {
    final gunung = ref.watch(gunungProvider(widget.gunungId));
    if (gunung == null) {
      return const Scaffold(
        appBar: DetailAppBar(title: 'Gambar Jalur'),
        body: Center(child: Text('Gunung tidak ditemukan.')),
      );
    }
    final km = _garis.length < 2 ? 0.0 : Geo.panjang(_garis) / 1000;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Gambar Jalur', style: AppTypography.headlineSm),
            Text(gunung.nama, style: AppTypography.bodySm),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Urungkan',
            onPressed: _riwayat.isEmpty ? null : _urungkan,
            icon: const Icon(Symbols.undo),
          ),
          IconButton(
            tooltip: 'Hapus semua',
            onPressed: _riwayat.isEmpty ? null : _hapusSemua,
            icon: const Icon(Symbols.delete_sweep),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: ref.watch(gambarPetaBuilderProvider)(
              ArgGambarPeta(
                gunung: gunung,
                garis: List.unmodifiable(_garis),
                pos: List.unmodifiable(_pos),
                onKetuk: _ketuk,
                onTahan: _tandaiPos,
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            top: 12,
            child: Material(
              color: AppColors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(AppRadius.md),
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Symbols.touch_app, color: AppColors.orange),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _garis.isEmpty
                            ? 'Ketuk peta di titik awal (basecamp), lalu terus ketuk mengikuti jalan setapak '
                                  'sampai puncak. Makin rapat titiknya, makin pas kelokannya.'
                            : 'Tekan lama di peta atau pakai "Tandai Titik" untuk menandai pos, mata air, area camp, '
                                  'titik sinyal, rawan, atau puncak.',
                        style: AppTypography.bodySm.c(AppColors.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 12),
          decoration: const BoxDecoration(
            color: AppColors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${_garis.length} titik garis · ${Fmt.km(km)} · ${_pos.length} titik penting',
                style: AppTypography.labelMd.copyWith(letterSpacing: 0, color: AppColors.inkVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _garis.isEmpty ? null : () => _tandaiPos(_garis.last),
                      icon: const Icon(Symbols.add_location_alt),
                      label: const Text('Tandai Titik'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PrimaryButton(
                      label: _memproses ? 'Memproses…' : 'Lanjut',
                      leadingIcon: Symbols.check,
                      onPressed: _garis.length < 2 || _memproses ? null : () => _lanjut(gunung),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
