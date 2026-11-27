import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/geo/geo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/chips.dart';
import '../../../data/db/database.dart';
import '../../../data/jalur_pengguna.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../../peta/map/penanda_peta.dart';
import '../../peta/peta_state.dart';

/// Titik yang ditandai pendaki lebih jauh dari ini dari garis jalur tidak disisipkan ke urutan pos.
const maksTitikDariJalurM = 500.0;

/// Titik tandaan pendaki yang diletakkan pada jalur: posisinya sepanjang garis & jaraknya dari garis.
class TitikDiJalur {
  const TitikDiJalur({required this.titik, required this.sepanjangM, required this.dariGarisM, this.setelah});

  final Waypoint titik;
  final double sepanjangM;
  final double dariGarisM;

  /// Nama pos jalur terakhir sebelum titik ini (null = sebelum pos pertama).
  final String? setelah;
}

/// Sepanjang garis (m) untuk sebuah pos: dari lokasinya bila ada, selain itu dari jarakKm katalog.
double sepanjangPos(PosPendakian p, List<LatLon> garis) =>
    p.lokasi != null && garis.length >= 2 ? Geo.proyeksi(p.lokasi!, garis).sepanjang : p.jarakKm * 1000;

/// Letakkan titik tandaan pada [jalur]: yang ≤ [maksTitikDariJalurM] dari garis masuk ke urutan;
/// sisanya dikembalikan sebagai `diLuar`.
({List<TitikDiJalur> diJalur, List<Waypoint> diLuar}) letakkanTitik(Jalur jalur, List<Waypoint> titik) {
  final garis = jalur.geometri;
  if (garis.length < 2) return (diJalur: const [], diLuar: titik);
  final posUrut = [for (final p in jalur.pos) (p.nama, sepanjangPos(p, garis))];
  final diJalur = <TitikDiJalur>[];
  final diLuar = <Waypoint>[];
  for (final w in titik) {
    final pr = Geo.proyeksi(LatLon(w.lat, w.lon), garis);
    if (pr.jarakKeGaris > maksTitikDariJalurM) {
      diLuar.add(w);
      continue;
    }
    String? setelah;
    for (final (nama, s) in posUrut) {
      if (s <= pr.sepanjang) setelah = nama;
    }
    diJalur.add(TitikDiJalur(titik: w, sepanjangM: pr.sepanjang, dariGarisM: pr.jarakKeGaris, setelah: setelah));
  }
  diJalur.sort((a, b) => a.sepanjangM.compareTo(b.sepanjangM));
  return (diJalur: diJalur, diLuar: diLuar);
}

/// Jadikan titik tandaan sebagai pos resmi jalur buatan sendiri (titiknya dipindah, bukan digandakan).
Future<void> jadikanPosJalur(WidgetRef ref, Jalur jalur, Waypoint w) async {
  final id = idDbJalurPengguna(jalur.id);
  final data = (ref.read(jalurPenggunaDbProvider).value ?? const []).where((d) => d.id == id).firstOrNull;
  if (data == null) return;
  final garis = jalur.geometri;
  final pos = [
    for (final j in jsonDecode(data.pos) as List) PosBaru.fromJson(j as Map<String, dynamic>),
    PosBaru(
      nama: w.nama,
      jenis: KategoriTitik.dariNama(w.kategori).jenisPos,
      titik: LatLon(w.lat, w.lon),
      elevasi: w.elevasi,
    ),
  ]..sort((a, b) => Geo.proyeksi(a.titik, garis).sepanjang.compareTo(Geo.proyeksi(b.titik, garis).sepanjang));
  final db = ref.read(databaseProvider);
  await db.perbaruiPosJalurPengguna(id!, jsonEncode([for (final p in pos) p.toJson()]));
  await db.hapusWaypoint(w.id);
}

/// Baris titik tandaan di urutan pos tab Jalur: pin berwarna kategori + letaknya terhadap jalur.
class BarisTitikSaya extends StatelessWidget {
  const BarisTitikSaya({
    super.key,
    required this.item,
    required this.terakhir,
    this.dilewati = false,
    this.onJadikanPos,
  });

  final TitikDiJalur item;
  final bool terakhir;

  /// Sudah dilewati pendaki (di belakang posisinya pada jalur aktif).
  final bool dilewati;

  /// Hanya untuk jalur buatan sendiri.
  final VoidCallback? onJadikanPos;

  @override
  Widget build(BuildContext context) {
    final w = item.titik;
    final g = gayaWaypoint(w.kategori);
    final letak = [
      item.setelah == null ? 'Sebelum pos pertama' : 'Setelah ${item.setelah}',
      item.dariGarisM < 15 ? 'tepat di jalur' : '${Fmt.ribuan(item.dariGarisM.round())} m dari jalur',
      if (w.elevasi != null) Fmt.mdpl(w.elevasi!.round()),
    ].join(' · ');
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 44,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                if (!terakhir)
                  Positioned(
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 3,
                      color: dilewati ? AppColors.green.withValues(alpha: 0.5) : AppColors.border,
                    ),
                  ),
                Container(
                  width: 30,
                  height: 30,
                  margin: const EdgeInsets.only(top: 8),
                  decoration: BoxDecoration(
                    color: g.warna,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 3),
                  ),
                  child: Icon(g.ikon, color: AppColors.white, size: 15),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                decoration: BoxDecoration(
                  color: g.warna.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: g.warna.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(child: Text(w.nama, style: AppTypography.titleMd.copyWith(fontSize: 15))),
                              const SizedBox(width: 6),
                              const StatusChip(label: 'Tandaanmu', tone: ChipTone.info, icon: Symbols.pin_drop),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text('${KategoriTitik.dariNama(w.kategori).label} · $letak', style: AppTypography.bodySm),
                          if (w.catatan.isNotEmpty)
                            Text('"${w.catatan}"', style: AppTypography.bodySm.copyWith(fontStyle: FontStyle.italic)),
                        ],
                      ),
                    ),
                    if (onJadikanPos != null)
                      TextButton(
                        onPressed: onJadikanPos,
                        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                        child: const Text('Jadikan pos'),
                      ),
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

/// Ringkasan titik tandaan yang jauh dari jalur ini (mis. di jalur lain).
class TitikDiLuarJalur extends StatelessWidget {
  const TitikDiLuarJalur({super.key, required this.titik});

  final List<Waypoint> titik;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.md)),
      child: Row(
        children: [
          const Icon(Symbols.wrong_location, color: AppColors.inkVariant, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${titik.length} titik tandaanmu lebih dari ${maksTitikDariJalurM.round()} m dari jalur ini '
              '(${titik.map((w) => w.nama).take(3).join(', ')}${titik.length > 3 ? ', …' : ''}). '
              'Titik itu tetap tampil di peta.',
              style: AppTypography.bodySm,
            ),
          ),
        ],
      ),
    );
  }
}

/// Daftar titik tandaan untuk gunung yang belum punya jalur (tab Jalur kosong).
class DaftarTitikTanpaJalur extends StatelessWidget {
  const DaftarTitikTanpaJalur({super.key, required this.titik});

  final List<Waypoint> titik;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Titik yang kamu tandai (${titik.length})', style: AppTypography.headlineSm),
        const SizedBox(height: 4),
        Text(
          'Belum terhubung jalur. Rekam jejak saat mendaki atau tambah jalur, lalu titik-titik ini '
          'ikut tampil di urutan pos.',
          style: AppTypography.bodySm,
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final w in titik)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: gayaWaypoint(w.kategori).warna,
              foregroundColor: AppColors.white,
              child: Icon(gayaWaypoint(w.kategori).ikon, size: 18),
            ),
            title: Text(w.nama, style: AppTypography.titleMd.copyWith(fontSize: 15)),
            subtitle: Text(
              [
                KategoriTitik.dariNama(w.kategori).label,
                if (w.elevasi != null) Fmt.mdpl(w.elevasi!.round()),
              ].join(' · '),
              style: AppTypography.bodySm,
            ),
          ),
      ],
    );
  }
}
