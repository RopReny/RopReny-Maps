import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/geo/geo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/app_bars.dart';
import '../../../core/widgets/buttons.dart';
import '../../../data/db/database.dart';
import '../../../data/jalur_pengguna.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../tambah_jalur.dart' show ikonJenisPos;
import '../widgets/dialog_titik.dart';
import '../widgets/gambar_jalur_map.dart';

/// Tambah, ubah, atau hapus titik penting (pos, mata air, camp, sinyal, rawan, ...) pada jalur buatan sendiri,
/// termasuk jalur dari GPX/KML & rekaman. Garis jalurnya tidak berubah.
class KelolaTitikScreen extends ConsumerStatefulWidget {
  const KelolaTitikScreen({super.key, required this.gunungId, required this.jalurId});

  final String gunungId;
  final String jalurId;

  @override
  ConsumerState<KelolaTitikScreen> createState() => _KelolaTitikScreenState();
}

class _KelolaTitikScreenState extends ConsumerState<KelolaTitikScreen> {
  /// Titik penting yang sedang disunting; null sampai data jalur termuat.
  List<PosBaru>? _pos;
  List<LatLon> _garis = const [];
  bool _berubah = false;
  bool _menyimpan = false;

  /// Titik yang lebih jauh dari ini tidak masuk akal sebagai titik di jalur.
  static const _maksDariGarisM = 300.0;

  void _muat(JalurPenggunaData d) {
    _garis = [for (final t in urai(d.titik)) t.titik];
    _pos = [for (final j in jsonDecode(d.pos) as List) PosBaru.fromJson(j as Map<String, dynamic>)];
  }

  double _sepanjang(LatLon p) => Geo.proyeksi(p, _garis).sepanjang;

  void _snack(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _tambah(LatLon p) async {
    final jarak = Geo.proyeksi(p, _garis).jarakKeGaris;
    if (jarak > _maksDariGarisM) {
      _snack('Terlalu jauh dari garis jalur (${Fmt.ribuan(jarak.round())} m). Ketuk lebih dekat ke garis.');
      return;
    }
    final baru = await showDialogTitik(
      context,
      titik: p,
      nomorPos: _pos!.where((x) => x.jenis == JenisPos.pos).length + 1,
    );
    if (baru == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pos!
        ..add(baru)
        ..sort((a, b) => _sepanjang(a.titik).compareTo(_sepanjang(b.titik)));
      _berubah = true;
    });
  }

  Future<void> _ubah(int i) async {
    final p = _pos![i];
    final baru = await showDialogTitik(context, titik: p.titik, nomorPos: i + 1, awal: p);
    if (baru == null) return;
    setState(() {
      _pos![i] = baru;
      _berubah = true;
    });
  }

  void _hapus(int i) => setState(() {
    _pos!.removeAt(i);
    _berubah = true;
  });

  Future<void> _simpan() async {
    setState(() => _menyimpan = true);
    await ref
        .read(databaseProvider)
        .perbaruiPosJalurPengguna(idDbJalurPengguna(widget.jalurId)!, jsonEncode([for (final p in _pos!) p.toJson()]));
    if (!mounted) return;
    _snack('${_pos!.length} titik penting tersimpan.');
    context.pop();
  }

  Future<bool> _bolehKeluar() async {
    if (!_berubah) return true;
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Buang perubahan?'),
        content: const Text('Titik penting yang kamu tambah atau ubah belum disimpan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Lanjut Edit')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Buang')),
        ],
      ),
    );
    return ya == true;
  }

  @override
  Widget build(BuildContext context) {
    final gunung = ref.watch(gunungProvider(widget.gunungId));
    final id = idDbJalurPengguna(widget.jalurId);
    final data = (ref.watch(jalurPenggunaDbProvider).value ?? const []).where((d) => d.id == id).firstOrNull;
    if (gunung == null || data == null) {
      return const Scaffold(
        appBar: DetailAppBar(title: 'Titik Penting'),
        body: Center(child: Text('Jalur tidak ditemukan.')),
      );
    }
    if (_pos == null) _muat(data);
    final pos = _pos!;

    return PopScope(
      canPop: !_berubah,
      onPopInvokedWithResult: (sudah, _) async {
        if (sudah) return;
        if (await _bolehKeluar() && context.mounted) {
          setState(() => _berubah = false);
          context.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Titik Penting', style: AppTypography.headlineSm),
              Text('Jalur ${data.nama} · ${gunung.nama}', style: AppTypography.bodySm),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ref.watch(gambarPetaBuilderProvider)(
                      ArgGambarPeta(
                        gunung: gunung,
                        garis: _garis,
                        pos: List.unmodifiable(pos),
                        onKetuk: _tambah,
                        onTahan: _tambah,
                        tampilkanSimpul: false,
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
                            const Icon(Symbols.add_location_alt, color: AppColors.orange),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Ketuk peta di dekat garis jalur untuk menambah pos, mata air, area camp, '
                                'titik sinyal, titik rawan, atau spot pemandangan.',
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
            ),
            const Divider(height: 1),
            Expanded(
              flex: 4,
              child: pos.isEmpty
                  ? Center(
                      child: Padding(
                        padding: AppSpacing.pagePadding,
                        child: Text(
                          'Belum ada titik penting. Ketuk peta untuk menambahkan.',
                          style: AppTypography.bodyMd,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      itemCount: pos.length,
                      separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                      itemBuilder: (_, i) {
                        final p = pos[i];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Color(int.parse('FF${warnaPos(p.jenis).substring(1)}', radix: 16)),
                            foregroundColor: AppColors.white,
                            child: Icon(ikonJenisPos(p.jenis), size: 20),
                          ),
                          title: Text(p.nama, style: AppTypography.titleMd),
                          subtitle: Text(
                            '${p.jenis.label} · km ${Fmt.desimal(_sepanjang(p.titik) / 1000)}',
                            style: AppTypography.bodySm,
                          ),
                          onTap: () => _ubah(i),
                          trailing: IconButton(
                            tooltip: 'Hapus ${p.nama}',
                            icon: const Icon(Symbols.delete, color: AppColors.red),
                            onPressed: () => _hapus(i),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 8, AppSpacing.page, 12),
            child: PrimaryButton(
              label: 'Simpan Titik Penting',
              leadingIcon: Symbols.save,
              onPressed: !_berubah || _menyimpan ? null : _simpan,
            ),
          ),
        ),
      ),
    );
  }
}
