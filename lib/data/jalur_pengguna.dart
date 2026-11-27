import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;

import '../core/geo/geo.dart';
import '../core/gpx/gpx.dart';
import 'db/database.dart';
import 'models/gunung.dart';
import 'models/jalur.dart';

/// Awalan id jalur buatan pengguna, mis. "u12".
const awalanJalurPengguna = 'u';

bool jalurBuatanPengguna(String jalurId) => RegExp('^$awalanJalurPengguna\\d+\$').hasMatch(jalurId);

int? idDbJalurPengguna(String jalurId) =>
    jalurBuatanPengguna(jalurId) ? int.tryParse(jalurId.substring(awalanJalurPengguna.length)) : null;

/// Tebak jenis titik dari namanya ("Pos 2", "Mata air", "Puncak", ...).
JenisPos jenisDariNama(String nama) {
  final n = nama.toLowerCase();
  if (RegExp(r'puncak|summit|peak|top').hasMatch(n)) return JenisPos.puncak;
  if (RegExp(r'basecamp|base camp|\bbc\b|start|parkir|registrasi|simaksi').hasMatch(n)) return JenisPos.basecamp;
  if (RegExp(r'air|water|sumber|spring|sungai|kali').hasMatch(n)) return JenisPos.sumberAir;
  if (RegExp(r'simpang|cabang|junction|pertigaan').hasMatch(n)) return JenisPos.persimpangan;
  if (RegExp(r'camp|kemah|tenda|ngecamp|flysheet').hasMatch(n)) return JenisPos.camp;
  if (RegExp(r'shelter|pondok|gubuk|shelter').hasMatch(n)) return JenisPos.shelter;
  if (RegExp(r'sinyal|signal|telkomsel').hasMatch(n)) return JenisPos.sinyal;
  if (RegExp(r'bahaya|rawan|jurang|longsor|hati-hati|danger').hasMatch(n)) return JenisPos.bahaya;
  if (RegExp(r'view|pemandangan|spot foto|sunrise|sunset').hasMatch(n)) return JenisPos.pemandangan;
  return JenisPos.pos;
}

/// Titik penting yang disimpan bersama jalur buatan pengguna.
class PosBaru {
  const PosBaru({required this.nama, required this.jenis, required this.titik, this.elevasi});

  final String nama;
  final JenisPos jenis;
  final LatLon titik;
  final double? elevasi;

  Map<String, dynamic> toJson() => {
    'nama': nama,
    'jenis': jenis.name,
    'lat': titik.lat,
    'lon': titik.lon,
    if (elevasi != null) 'ele': elevasi,
  };

  factory PosBaru.fromJson(Map<String, dynamic> j) => PosBaru(
    nama: j['nama'] as String,
    jenis: JenisPos.values.asNameMap()[j['jenis']] ?? JenisPos.pos,
    titik: LatLon((j['lat'] as num).toDouble(), (j['lon'] as num).toDouble()),
    elevasi: (j['ele'] as num?)?.toDouble(),
  );
}

/// Draf jalur sebelum disimpan: sudah diarahkan basecamp → puncak, disederhanakan, dan dianalisis.
class DrafJalur {
  DrafJalur._({
    required this.titik,
    required this.pos,
    required this.dibalik,
    required this.jarakKePuncakM,
    required this.waypointDiabaikan,
  });

  /// Garis basecamp → puncak.
  final List<TitikGpx> titik;

  /// Titik penting di sepanjang jalur (terurut dari basecamp).
  final List<PosBaru> pos;

  /// true bila berkas aslinya berarah puncak → basecamp (mis. rekaman turun) lalu dibalik.
  final bool dibalik;

  /// Jarak titik jalur terdekat ke puncak gunung (untuk memeriksa gunungnya benar).
  final double jarakKePuncakM;

  /// Waypoint di berkas yang terlalu jauh (> 300 m) dari garis sehingga tidak dipakai.
  final int waypointDiabaikan;

  static const _maksJarakWaypointM = 300.0;

  /// Garis yang menjauh > 15 km dari puncak kemungkinan besar gunung yang salah.
  static const batasJauhM = 15000.0;

  bool get jauhDariGunung => jarakKePuncakM > batasJauhM;

  List<LatLon> get garis => [for (final t in titik) t.titik];

  double get panjangM => Geo.panjang(garis);

  bool get adaElevasi => titik.where((t) => t.elevasi != null).length >= titik.length / 2;

  int get naikM => adaElevasi ? hitungNaikM(titik) : 0;

  /// Buat draf dari garis & waypoint berkas/rekaman untuk [gunung].
  /// [posDipilih]: titik yang jenisnya sudah dipilih pengguna (mis. saat menggambar di peta).
  factory DrafJalur.dari({
    required List<TitikGpx> titik,
    List<WaypointGpx> waypoint = const [],
    List<PosBaru> posDipilih = const [],
    required Gunung gunung,
  }) {
    var garis = Gpx.sederhanakan(titik);
    // Arahkan basecamp → puncak: ujung yang lebih dekat ke puncak menjadi akhir.
    final dibalik =
        garis.length >= 2 && Geo.jarak(garis.first.titik, gunung.pusat) < Geo.jarak(garis.last.titik, gunung.pusat);
    if (dibalik) garis = garis.reversed.toList();
    final latlon = [for (final t in garis) t.titik];
    final kePuncak = latlon.isEmpty ? double.infinity : Geo.proyeksi(gunung.pusat, latlon).jarakKeGaris;

    // Waypoint dekat garis → pos, diurutkan menurut jaraknya dari basecamp.
    final kandidat = <({PosBaru pos, double sepanjang})>[];
    var diabaikan = 0;
    final semua = [
      for (final w in waypoint) PosBaru(nama: w.nama, jenis: jenisDariNama(w.nama), titik: w.titik, elevasi: w.elevasi),
      ...posDipilih,
    ];
    for (final pb in semua) {
      final p = Geo.proyeksi(pb.titik, latlon);
      if (p.jarakKeGaris > _maksJarakWaypointM) {
        diabaikan++;
        continue;
      }
      kandidat.add((pos: pb, sepanjang: p.sepanjang));
    }
    kandidat.sort((a, b) => a.sepanjang.compareTo(b.sepanjang));
    final pos = [for (final k in kandidat) k.pos];

    // Pastikan selalu ada titik awal (basecamp) & akhir (puncak) agar navigasi pos bekerja.
    final panjang = Geo.panjang(latlon);
    if (latlon.isNotEmpty) {
      final adaAwal = kandidat.isNotEmpty && kandidat.first.sepanjang < 150;
      final adaAkhir = kandidat.isNotEmpty && panjang - kandidat.last.sepanjang < 150;
      if (!adaAwal) {
        pos.insert(
          0,
          PosBaru(nama: 'Titik awal', jenis: JenisPos.basecamp, titik: latlon.first, elevasi: garis.first.elevasi),
        );
      }
      if (!adaAkhir) {
        final dekatPuncak = Geo.jarak(latlon.last, gunung.pusat) < 500;
        pos.add(
          PosBaru(
            nama: dekatPuncak ? 'Puncak ${gunung.nama.replaceFirst('Gunung ', '')}' : 'Titik akhir',
            jenis: dekatPuncak ? JenisPos.puncak : JenisPos.pos,
            titik: latlon.last,
            elevasi: garis.last.elevasi,
          ),
        );
      }
    }
    return DrafJalur._(
      titik: garis,
      pos: pos,
      dibalik: dibalik,
      jarakKePuncakM: kePuncak,
      waypointDiabaikan: diabaikan,
    );
  }

  /// Baris database untuk disimpan.
  JalurPenggunaCompanion keCompanion({required String gunungId, required String nama, required String sumber}) =>
      JalurPenggunaCompanion.insert(
        gunungId: gunungId,
        nama: nama,
        titik: kodekanTitik(titik),
        pos: Value(jsonEncode([for (final p in pos) p.toJson()])),
        sumber: sumber,
        dibuat: DateTime.now(),
      );
}

String kodekanTitik(List<TitikGpx> titik) => titik
    .map(
      (t) =>
          '${t.titik.lat.toStringAsFixed(6)},${t.titik.lon.toStringAsFixed(6)},${t.elevasi?.toStringAsFixed(1) ?? ''}',
    )
    .join(';');

List<TitikGpx> urai(String s) => [
  for (final b in s.split(';'))
    if (b.isNotEmpty)
      TitikGpx(
        LatLon(double.parse(b.split(',')[0]), double.parse(b.split(',')[1])),
        elevasi: b.split(',').length > 2 ? double.tryParse(b.split(',')[2]) : null,
      ),
];

/// Total elevasi naik (m); ambang 3 m meredam derau elevasi GPS.
int hitungNaikM(List<TitikGpx> titik) {
  var naik = 0.0;
  double? sebelum;
  for (final t in titik) {
    final e = t.elevasi;
    if (e == null) continue;
    if (sebelum == null) {
      sebelum = e;
    } else if ((e - sebelum).abs() >= 3) {
      if (e > sebelum) naik += e - sebelum;
      sebelum = e;
    }
  }
  return naik.round();
}

/// Estimasi waktu naik (aturan Naismith): 4 km/jam + 1 jam per 600 m naik, dalam rentang "5–6".
String estimasiWaktu(double km, int naikM) {
  final jam = km / 4 + naikM / 600;
  final bawah = math.max(1, jam.floor());
  final atas = math.max(bawah + 1, jam.ceil() + (jam > 4 ? 1 : 0));
  return '$bawah–$atas';
}

/// Ubah baris database menjadi [Jalur] yang dipakai seluruh aplikasi (navigasi, peta, detail).
Jalur jalurDariPengguna(JalurPenggunaData d, {required String kode}) {
  final titik = urai(d.titik);
  final garis = [for (final t in titik) t.titik];
  final panjangM = Geo.panjang(garis);
  final km = panjangM / 1000;
  final adaElevasi = titik.where((t) => t.elevasi != null).length >= titik.length / 2;

  final naikM = adaElevasi ? hitungNaikM(titik) : 0;

  // Profil elevasi ±40 sampel.
  final profil = <TitikElevasi>[];
  if (adaElevasi && titik.length >= 2) {
    final langkah = math.max(1, titik.length ~/ 40);
    var jarak = 0.0;
    for (var i = 0; i < titik.length; i++) {
      if (i > 0) jarak += Geo.jarak(titik[i - 1].titik, titik[i].titik);
      final e = titik[i].elevasi;
      if (e != null && (i % langkah == 0 || i == titik.length - 1)) {
        profil.add((km: jarak / 1000, elevasi: e.round()));
      }
    }
  }

  int elevasiDi(LatLon p, double? ele) {
    if (ele != null) return ele.round();
    if (!adaElevasi) return 0;
    final terdekat = titik.reduce((a, b) => Geo.jarak(a.titik, p) <= Geo.jarak(b.titik, p) ? a : b);
    return terdekat.elevasi?.round() ?? 0;
  }

  final posBaru = [for (final j in jsonDecode(d.pos) as List) PosBaru.fromJson(j as Map<String, dynamic>)];
  final pos = [
    for (final p in posBaru)
      PosPendakian(
        nama: p.nama,
        elevasi: elevasiDi(p.titik, p.elevasi),
        jarakKm: garis.length < 2 ? 0 : Geo.proyeksi(p.titik, garis).sepanjang / 1000,
        jenis: p.jenis,
        deskripsi: '',
        lokasi: p.titik,
      ),
  ]..sort((a, b) => a.jarakKm.compareTo(b.jarakKm));
  final airs = [
    for (final p in pos)
      if (p.jenis == JenisPos.sumberAir) p.nama,
  ];
  final kemiringan = panjangM == 0 ? 0 : (naikM / panjangM * 100).round();
  final jam = km / 4 + naikM / 600;
  final awal = pos.where((p) => p.jenis == JenisPos.basecamp).firstOrNull;

  return Jalur(
    id: '$awalanJalurPengguna${d.id}',
    gunungId: d.gunungId,
    kode: kode,
    nama: d.nama,
    basecamp: Basecamp(
      nama: awal?.nama ?? 'Titik awal',
      alamat: 'Jalur buatan sendiri',
      ketinggian: titik.isEmpty ? 0 : elevasiDi(titik.first.titik, titik.first.elevasi),
    ),
    deskripsi: 'Jalur buatan sendiri dari ${d.sumber}.',
    label: 'Buatan Saya',
    jarakKm: double.parse(km.toStringAsFixed(1)),
    elevasiNaik: naikM,
    waktu: estimasiWaktu(km, naikM),
    ritme: 'Ritme normal',
    mataAir: airs.isEmpty ? 'Belum ditandai' : airs.join(', '),
    jumlahSumberAir: airs.length,
    kemiringan: kemiringan,
    kemiringanLabel: kemiringan < 10 ? 'Landai' : (kemiringan < 20 ? 'Sedang' : 'Curam'),
    kesulitan: jam < 4 ? 'Mudah' : (jam < 8 ? 'Sedang' : 'Sulit'),
    grade: jam < 4 ? 'Grade 1' : (jam < 8 ? 'Grade 2' : 'Grade 3'),
    batasSinyal: 'Belum diketahui',
    rekomendasiProfil: 'Jalur buatan sendiri',
    rekomendasiDeskripsi:
        'Dibuat dari ${d.sumber}. Periksa kembali garis & posnya sebelum dipakai sebagai satu-satunya panduan.',
    pos: pos,
    profil: profil,
    geometri: garis,
    terverifikasi: true,
    sumber: d.sumber,
  );
}
