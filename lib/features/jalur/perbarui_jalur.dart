import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/geo/geo.dart';
import '../../core/gpx/gpx.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/buttons.dart';
import '../../data/db/database.dart';
import '../../data/jalur_pengguna.dart';
import '../../data/models/gunung.dart';
import '../../data/providers.dart';
import '../pendakian/screens/ringkasan_screen.dart' show tanggalPendek;
import 'cari_jalur_osm.dart';
import 'tambah_jalur.dart';

/// "Perbarui Jalur": jalur di lapangan berubah (longsor, jalur baru dibuka, dll.). Garis diganti dari rekaman,
/// berkas GPX/KML, atau OpenStreetMap terbaru; titik penting lama dipertahankan bila masih di dekat garis baru.
/// Mengembalikan true bila jalur diperbarui.
Future<bool> perbaruiJalur(
  BuildContext context,
  WidgetRef ref, {
  required Gunung gunung,
  required String jalurId,
}) async {
  final id = idDbJalurPengguna(jalurId);
  final data = (ref.read(jalurPenggunaDbProvider).value ?? const []).where((d) => d.id == id).firstOrNull;
  if (data == null) return false;

  final sumber = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => _PilihSumberBaru(nama: data.nama),
  );
  if (sumber == null || !context.mounted) return false;

  BahanJalur? bahan;
  switch (sumber) {
    case 'rekaman':
      bahan = await ambilDariRekaman(context, ref);
    case 'berkas':
      bahan = await ambilDariBerkas(context, ref);
    case 'osm':
      bahan = await _dariOsm(context, ref, gunung);
  }
  if (bahan == null || !context.mounted) return false;

  final posLama = [for (final j in jsonDecode(data.pos) as List) PosBaru.fromJson(j as Map<String, dynamic>)];
  final draf = DrafJalur.dari(
    titik: bahan.titik,
    waypoint: bahan.waypoint,
    posDipilih: [...posLama, ...bahan.pos],
    gunung: gunung,
  );
  final garisBaru = draf.garis;
  final dibuang = [
    for (final p in posLama)
      if (Geo.proyeksi(p.titik, garisBaru).jarakKeGaris > 300) p,
  ];

  final ya = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _Pratinjau(lama: data, draf: draf, dibuang: dibuang, asalBaru: bahan!.asal),
  );
  if (ya != true) return false;

  await ref
      .read(databaseProvider)
      .perbaruiGarisJalurPengguna(
        id!,
        titik: kodekanTitik(draf.titik),
        pos: jsonEncode([for (final p in draf.pos) p.toJson()]),
        sumber: '${bahan.asal} · diperbarui ${tanggalPendek(DateTime.now())}',
      );
  return true;
}

Future<BahanJalur?> _dariOsm(BuildContext context, WidgetRef ref, Gunung gunung) async {
  ref.invalidate(jalurOsmProvider(gunung.id)); // ambil data OSM terbaru
  final List<JalurOsm> daftar;
  try {
    daftar = await ref.read(jalurOsmProvider(gunung.id).future);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Gagal menghubungi OpenStreetMap. Pastikan ada internet.')));
    }
    return null;
  }
  if (!context.mounted) return null;
  if (daftar.isEmpty) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Tidak ada jalur menuju puncak ini di OpenStreetMap.')));
    return null;
  }
  final j = daftar.length == 1
      ? daftar.single
      : await showModalBottomSheet<JalurOsm>(
          context: context,
          useRootNavigator: true,
          showDragHandle: true,
          builder: (c) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final j in daftar)
                  ListTile(
                    leading: const Icon(Symbols.route),
                    title: Text(j.nama),
                    subtitle: Text(Fmt.km(j.panjangM / 1000)),
                    onTap: () => Navigator.pop(c, j),
                  ),
              ],
            ),
          ),
        );
  if (j == null) return null;
  return (
    titik: await titikDenganElevasi(ref, j.garis),
    waypoint: const <WaypointGpx>[],
    pos: const <PosBaru>[],
    nama: j.nama,
    asal: 'OpenStreetMap (© kontributor OpenStreetMap)',
  );
}

class _PilihSumberBaru extends StatelessWidget {
  const _PilihSumberBaru({required this.nama});

  final String nama;

  @override
  Widget build(BuildContext context) {
    Widget opsi(String nilai, IconData ikon, String judul, String isi) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.card,
        borderRadius: AppRadius.card,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
          leading: Icon(ikon, color: AppColors.navy, size: 28),
          title: Text(judul, style: AppTypography.titleMd),
          subtitle: Text(isi, style: AppTypography.bodySm),
          trailing: const Icon(Symbols.chevron_right),
          onTap: () => Navigator.pop(context, nilai),
        ),
      ),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Perbarui Jalur $nama', style: AppTypography.headlineSm),
            const SizedBox(height: 4),
            Text(
              'Jalur di lapangan berubah? Ganti garisnya dengan data baru. Titik penting yang masih berada '
              'di dekat garis baru tetap dipakai.',
              style: AppTypography.bodyMd,
            ),
            const SizedBox(height: AppSpacing.md),
            opsi('rekaman', Symbols.footprint, 'Dari rekaman terbaru saya', 'Jejak pendakianmu lewat jalur yang baru'),
            opsi('berkas', Symbols.upload_file, 'Dari berkas GPX / KML', 'Ekspor terbaru dari Strava, Wikiloc, dll.'),
            opsi('osm', Symbols.travel_explore, 'Dari OpenStreetMap terbaru', 'Ambil ulang data jalan setapak OSM'),
          ],
        ),
      ),
    );
  }
}

/// Perbandingan lama ↔ baru sebelum menyimpan.
class _Pratinjau extends StatelessWidget {
  const _Pratinjau({required this.lama, required this.draf, required this.dibuang, required this.asalBaru});

  final JalurPenggunaData lama;
  final DrafJalur draf;
  final List<PosBaru> dibuang;
  final String asalBaru;

  @override
  Widget build(BuildContext context) {
    final titikLama = urai(lama.titik);
    final kmLama = Geo.panjang([for (final t in titikLama) t.titik]) / 1000;
    final kmBaru = draf.panjangM / 1000;
    Widget baris(String label, String sebelum, String sesudah) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTypography.bodyMd)),
          Text(sebelum, style: AppTypography.bodyMd.copyWith(color: AppColors.inkVariant)),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Symbols.arrow_forward, size: 16, color: AppColors.inkVariant),
          ),
          Text(sesudah, style: AppTypography.titleMd),
        ],
      ),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Periksa Pembaruan', style: AppTypography.headlineSm),
            Text('Jalur ${lama.nama} · data baru dari $asalBaru', style: AppTypography.bodySm),
            const SizedBox(height: AppSpacing.md),
            baris('Panjang', Fmt.km(kmLama), Fmt.km(kmBaru)),
            baris('Elevasi naik', Fmt.naik(hitungNaikM(titikLama)), draf.adaElevasi ? Fmt.naik(draf.naikM) : '—'),
            baris(
              'Estimasi',
              '${estimasiWaktu(kmLama, hitungNaikM(titikLama))} jam',
              '${estimasiWaktu(kmBaru, draf.naikM)} jam',
            ),
            baris('Titik penting', '${(jsonDecode(lama.pos) as List).length}', '${draf.pos.length}'),
            if (dibuang.isNotEmpty) ...[
              const SizedBox(height: 10),
              Material(
                color: AppColors.orangeSoft.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    '${dibuang.length} titik lama tidak lagi berada di jalur dan akan dibuang: '
                    '${dibuang.map((p) => p.nama).join(', ')}. Kamu bisa menambahkannya lagi lewat '
                    'Kelola Titik Penting.',
                    style: AppTypography.bodySm.c(AppColors.ink),
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PrimaryButton(
              label: 'Perbarui Jalur',
              leadingIcon: Symbols.sync,
              onPressed: () => Navigator.pop(context, true),
            ),
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ],
        ),
      ),
    );
  }
}
