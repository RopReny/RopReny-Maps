import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../core/gpx/berkas_jalur.dart';
import '../../core/gpx/gpx.dart';
import '../../core/router/routes.dart';
import '../../core/geo/geo.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/buttons.dart';
import '../../data/jalur_pengguna.dart';
import '../../data/models/gunung.dart';
import '../../data/models/jalur.dart';
import '../../data/providers.dart';
import '../gunung/cari_gunung_service.dart';
import '../pendakian/ringkasan_provider.dart';
import '../peta/peta_state.dart' show KategoriTitik;
import 'rencana_state.dart';
import '../pendakian/screens/ringkasan_screen.dart' show tanggalPendek;

/// Berkas yang dipilih pengguna: nama + isi teks. Bisa diganti di pengujian.
typedef BerkasDipilih = ({String nama, String isi});

final pemilihBerkasProvider = Provider<Future<BerkasDipilih?> Function()>(
  (ref) => () async {
    final hasil = await FilePicker.pickFiles(type: FileType.any);
    if (hasil.isEmpty) return null;
    final f = hasil.single;
    return (nama: f.name, isi: utf8.decode(await f.readAsBytes(), allowMalformed: true));
  },
);

/// Alur "Tambah jalur sendiri": pilih sumber (berkas GPX/KML, gambar di peta, atau rekaman),
/// periksa, lalu simpan. Mengembalikan id jalur baru (mis. "u3") bila tersimpan.
Future<String?> tambahJalurSendiri(BuildContext context, WidgetRef ref, Gunung gunung) async {
  final sumber = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => _PilihSumber(gunung: gunung),
  );
  if (sumber == null || !context.mounted) return null;
  if (sumber == 'gambar') return context.push<String>(Routes.gambarJalur(gunung.id));

  final Future<BahanJalur?> ambil = sumber == 'berkas' ? ambilDariBerkas(context, ref) : ambilDariRekaman(context, ref);
  final bahan = await ambil;
  if (bahan == null || !context.mounted) return null;

  final draf = DrafJalur.dari(titik: bahan.titik, waypoint: bahan.waypoint, posDipilih: bahan.pos, gunung: gunung);
  return showSimpanJalurSheet(context, gunung: gunung, draf: draf, namaAwal: bahan.nama, asal: bahan.asal);
}

/// Lembar "Periksa Jalur": nama, ringkasan, titik penting, peringatan, lalu simpan ke database.
Future<String?> showSimpanJalurSheet(
  BuildContext context, {
  required Gunung gunung,
  required DrafJalur draf,
  required String namaAwal,
  required String asal,
}) => showModalBottomSheet<String>(
  context: context,
  useRootNavigator: true,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (c) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
    child: _SimpanJalurSheet(gunung: gunung, draf: draf, namaAwal: namaAwal, asal: asal),
  ),
);

/// Hapus jalur buatan sendiri (dengan konfirmasi), termasuk GPX pengganti garisnya & rencana yang memakainya.
/// Mengembalikan true bila terhapus.
Future<bool> hapusJalurBuatan(BuildContext context, WidgetRef ref, Jalur jalur) async {
  final ya = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Hapus ${jalur.namaLengkap}?'),
      content: const Text('Jalur buatan ini akan dihapus dari perangkat. Rekaman pendakianmu tidak ikut terhapus.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
      ],
    ),
  );
  if (ya != true) return false;
  final r = ref.read(rencanaProvider);
  if (r != null && (r.naikId == jalur.id || r.turunId == jalur.id)) {
    ref.read(rencanaProvider.notifier).hapus();
    // Tetap di gunung yang sama (tanpa jalur), bukan kembali ke gunung bawaan.
    ref.read(gunungPetaProvider.notifier).atur(jalur.gunungId);
  }
  final db = ref.read(databaseProvider);
  for (final g in await db.semuaJalurImpor().first) {
    if (g.jalurId == jalur.id) await db.hapusJalurImpor(g.id);
  }
  await db.hapusJalurPengguna(idDbJalurPengguna(jalur.id)!);
  return true;
}

void _snack(BuildContext context, String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

/// Garis (mis. dari OpenStreetMap) + ketinggian dari Open-Meteo untuk maks. ±500 titik sepanjang garis.
/// Tanpa internet: titik tanpa ketinggian.
Future<List<TitikGpx>> titikDenganElevasi(WidgetRef ref, List<LatLon> garis) async {
  final langkah = math.max(1, (garis.length / 500).ceil());
  final sampel = [
    for (var i = 0; i < garis.length; i += langkah) garis[i],
    if ((garis.length - 1) % langkah != 0) garis.last,
  ];
  final ele = await ref.read(cariGunungServiceProvider).ketinggianBanyak(sampel);
  return [for (var i = 0; i < sampel.length; i++) TitikGpx(sampel[i], elevasi: ele?[i])];
}

/// Bahan jalur: garis, waypoint berkas (jenis ditebak dari nama), titik yang jenisnya sudah pasti, nama & asal.
typedef BahanJalur = ({List<TitikGpx> titik, List<WaypointGpx> waypoint, List<PosBaru> pos, String nama, String asal});

Future<BahanJalur?> ambilDariBerkas(BuildContext context, WidgetRef ref) async {
  final berkas = await ref.read(pemilihBerkasProvider)();
  if (berkas == null || !context.mounted) return null;
  if (berkas.nama.toLowerCase().endsWith('.kmz')) {
    _snack(context, 'Berkas KMZ (terkompresi) belum didukung. Ekspor ulang sebagai GPX atau KML.');
    return null;
  }
  try {
    final b = BacaBerkasJalur.baca(berkas.isi);
    final namaBerkas = berkas.nama.replaceFirst(RegExp(r'\.(gpx|kml|xml)$', caseSensitive: false), '');
    return (
      titik: b.titik,
      waypoint: b.waypoint,
      pos: const <PosBaru>[],
      nama: b.nama ?? namaBerkas,
      asal: 'berkas ${berkas.nama}',
    );
  } on FormatException catch (e) {
    _snack(context, e.message);
    return null;
  }
}

Future<BahanJalur?> ambilDariRekaman(BuildContext context, WidgetRef ref) async {
  final trackId = await showModalBottomSheet<int>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => const FractionallySizedBox(heightFactor: 0.7, child: _PilihRekaman()),
  );
  if (trackId == null) return null;
  final db = ref.read(databaseProvider);
  final track = await db.track(trackId);
  final titik = await db.titikTrack(trackId);
  final wp = await db.waypointTrack(trackId);
  if (!context.mounted) return null;
  if (titik.length < 2) {
    _snack(context, 'Rekaman ini tidak punya cukup titik GPS untuk dijadikan jalur.');
    return null;
  }
  final tanggal = tanggalPendek(track?.mulai ?? DateTime.now());
  return (
    titik: [for (final t in titik) TitikGpx(LatLon(t.lat, t.lon), elevasi: t.elevasi, waktu: t.waktu)],
    waypoint: const <WaypointGpx>[],
    // Kategori titik dari lapangan langsung menjadi jenis pos jalur (Basecamp, Pos, Mata air, ...).
    pos: [
      for (final w in wp)
        PosBaru(
          nama: w.nama,
          jenis: KategoriTitik.dariNama(w.kategori).jenisPos,
          titik: LatLon(w.lat, w.lon),
          elevasi: w.elevasi,
        ),
    ],
    nama: 'Rekaman $tanggal',
    asal: 'rekaman pendakian $tanggal',
  );
}

class _PilihSumber extends StatelessWidget {
  const _PilihSumber({required this.gunung});

  final Gunung gunung;

  @override
  Widget build(BuildContext context) {
    Widget opsi(String nilai, IconData ikon, String judul, String isi) => Material(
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
    );
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tambah Jalur Sendiri', style: AppTypography.headlineSm),
            const SizedBox(height: 4),
            Text(
              'Jalur baru untuk ${gunung.nama}. Setelah disimpan, jalur bisa dipilih untuk navigasi pos '
              '& peringatan keluar jalur, sama seperti jalur bawaan.',
              style: AppTypography.bodyMd,
            ),
            const SizedBox(height: AppSpacing.md),
            opsi(
              'berkas',
              Symbols.upload_file,
              'Impor berkas GPX / KML',
              'Dari Strava, Wikiloc, AllTrails, Gaia GPS, Garmin, Google Earth, atau aplikasi lain',
            ),
            const SizedBox(height: 10),
            opsi(
              'gambar',
              Symbols.draw,
              'Gambar di peta',
              'Ketuk titik demi titik di peta gunung ini, lalu tandai pos & mata air',
            ),
            const SizedBox(height: 10),
            opsi(
              'rekaman',
              Symbols.route,
              'Dari rekaman pendakian saya',
              'Pakai jejak yang pernah kamu rekam di RopReny Maps',
            ),
          ],
        ),
      ),
    );
  }
}

class _PilihRekaman extends ConsumerWidget {
  const _PilihRekaman();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final riwayat = ref.watch(riwayatProvider).value ?? const [];
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Pilih Rekaman', style: AppTypography.headlineSm),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: riwayat.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada rekaman. Rekam pendakianmu dari tab Peta, lalu jadikan jalur di sini.',
                      style: AppTypography.bodyMd,
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.separated(
                    itemCount: riwayat.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final t = riwayat[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Symbols.footprint, color: AppColors.navy),
                        title: Text(tanggalPendek(t.mulai), style: AppTypography.titleMd),
                        subtitle: Text(
                          '${Fmt.km(t.jarakM / 1000)} · ${Fmt.naik(t.naikM.round())}',
                          style: AppTypography.bodySm,
                        ),
                        trailing: const Icon(Symbols.chevron_right),
                        onTap: () => Navigator.pop(context, t.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Pratinjau & simpan: nama jalur, ringkasan, titik penting, dan peringatan bila mencurigakan.
class _SimpanJalurSheet extends ConsumerStatefulWidget {
  const _SimpanJalurSheet({required this.gunung, required this.draf, required this.namaAwal, required this.asal});

  final Gunung gunung;
  final DrafJalur draf;
  final String namaAwal;
  final String asal;

  @override
  ConsumerState<_SimpanJalurSheet> createState() => _SimpanJalurSheetState();
}

class _SimpanJalurSheetState extends ConsumerState<_SimpanJalurSheet> {
  late final _nama = TextEditingController(text: widget.namaAwal);
  bool _menyimpan = false;

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final nama = _nama.text.trim();
    if (nama.isEmpty) return;
    setState(() => _menyimpan = true);
    final id = await ref
        .read(databaseProvider)
        .simpanJalurPengguna(widget.draf.keCompanion(gunungId: widget.gunung.id, nama: nama, sumber: widget.asal));
    if (!mounted) return;
    Navigator.pop(context, '$awalanJalurPengguna$id');
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.draf;
    final km = d.panjangM / 1000;
    final naik = d.naikM;
    Widget angka(String label, String nilai) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.bodySm.c(AppColors.telemetryGray)),
          const SizedBox(height: 2),
          Text(nilai, style: AppTypography.telemetrySm),
        ],
      ),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Periksa Jalur', style: AppTypography.headlineSm),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _nama,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama jalur', hintText: 'mis. Via Selo'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                angka('Panjang', Fmt.km(km)),
                angka('Naik', d.adaElevasi ? Fmt.naik(naik) : '—'),
                angka('Estimasi', '${estimasiWaktu(km, naik)} jam'),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Titik penting (${d.pos.length})', style: AppTypography.bodyMd.w(600).c(AppColors.telemetryGray)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final p in d.pos)
                  Chip(
                    avatar: Icon(ikonJenisPos(p.jenis), size: 16, color: AppColors.navy),
                    label: Text(p.nama),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (d.dibalik)
              _Catatan(
                ikon: Symbols.swap_vert,
                teks: 'Arah berkas dibalik agar dimulai dari bawah dan berakhir di dekat puncak.',
              ),
            if (d.waypointDiabaikan > 0)
              _Catatan(
                ikon: Symbols.info,
                teks: '${d.waypointDiabaikan} titik di berkas diabaikan karena lebih dari 300 m dari garis jalur.',
              ),
            if (!d.adaElevasi)
              _Catatan(
                ikon: Symbols.info,
                teks: 'Berkas tidak berisi ketinggian — elevasi naik & profil elevasi tidak tersedia.',
              ),
            if (d.jauhDariGunung)
              _Catatan(
                ikon: Symbols.warning,
                bahaya: true,
                teks:
                    'Jalur ini berjarak ${Fmt.km(d.jarakKePuncakM / 1000)} dari puncak ${widget.gunung.nama}. '
                    'Pastikan kamu memilih gunung yang benar.',
              ),
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              label: d.jauhDariGunung ? 'Tetap Simpan Jalur' : 'Simpan Jalur',
              leadingIcon: Symbols.save,
              onPressed: _menyimpan || _nama.text.trim().isEmpty ? null : _simpan,
            ),
          ],
        ),
      ),
    );
  }
}

IconData ikonJenisPos(JenisPos j) => switch (j) {
  JenisPos.camp => Symbols.camping,
  JenisPos.shelter => Symbols.cottage,
  JenisPos.sinyal => Symbols.signal_cellular_alt,
  JenisPos.bahaya => Symbols.warning,
  JenisPos.pemandangan => Symbols.photo_camera,
  JenisPos.basecamp => Symbols.cottage,
  JenisPos.sumberAir => Symbols.water_drop,
  JenisPos.puncak => Symbols.flag,
  JenisPos.persimpangan => Symbols.fork_right,
  JenisPos.titikTemu => Symbols.groups,
  JenisPos.pos => Symbols.location_on,
};

class _Catatan extends StatelessWidget {
  const _Catatan({required this.ikon, required this.teks, this.bahaya = false});

  final IconData ikon;
  final String teks;
  final bool bahaya;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: bahaya ? AppColors.red : AppColors.inkVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(teks, style: AppTypography.bodySm.copyWith(color: bahaya ? AppColors.red : null)),
          ),
        ],
      ),
    );
  }
}
