import 'package:flutter/widgets.dart';

import '../../core/geo/geo.dart';

class Basecamp {
  const Basecamp({required this.nama, required this.alamat, required this.ketinggian});

  final String nama;
  final String alamat;
  final int ketinggian;
}

enum JenisPos {
  basecamp('Basecamp'),
  pos('Pos'),
  sumberAir('Mata air'),
  persimpangan('Persimpangan'),
  titikTemu('Titik temu jalur'),
  puncak('Puncak'),
  camp('Area camp'),
  shelter('Shelter / pondok'),
  sinyal('Ada sinyal HP'),
  bahaya('Rawan / bahaya'),
  pemandangan('Spot pemandangan');

  const JenisPos(this.label);

  final String label;

  /// Jenis yang bisa dipilih pengguna saat menandai titik penting jalurnya sendiri.
  static const pilihanPengguna = [
    basecamp,
    pos,
    sumberAir,
    camp,
    shelter,
    persimpangan,
    sinyal,
    bahaya,
    pemandangan,
    puncak,
  ];
}

enum NadaTag { netral, info, hati, sukses }

class TagPos {
  const TagPos(this.ikon, this.label, [this.nada = NadaTag.netral]);

  final IconData ikon;
  final String label;
  final NadaTag nada;
}

class PosPendakian {
  const PosPendakian({
    required this.nama,
    required this.elevasi,
    required this.jarakKm,
    required this.jenis,
    required this.deskripsi,
    this.subjudul,
    this.tags = const [],
    this.lokasi,
  });

  final String nama;
  final int elevasi;

  /// Jarak dari basecamp.
  final double jarakKm;
  final JenisPos jenis;
  final String deskripsi;
  final String? subjudul;
  final List<TagPos> tags;

  /// Koordinat pos. Null bila belum dipetakan.
  final LatLon? lokasi;
}

/// Titik profil elevasi: jarak (km) dari basecamp dan ketinggian (mdpl).
typedef TitikElevasi = ({double km, int elevasi});

class Jalur {
  const Jalur({
    required this.id,
    required this.gunungId,
    required this.kode,
    required this.nama,
    required this.basecamp,
    required this.deskripsi,
    required this.label,
    required this.jarakKm,
    required this.elevasiNaik,
    required this.waktu,
    required this.ritme,
    required this.mataAir,
    required this.jumlahSumberAir,
    required this.kemiringan,
    required this.kemiringanLabel,
    required this.kesulitan,
    required this.grade,
    required this.batasSinyal,
    required this.rekomendasiProfil,
    required this.rekomendasiDeskripsi,
    required this.pos,
    required this.profil,
    this.geometri = const [],
    this.terverifikasi = false,
    this.sumber = 'Perkiraan (belum disurvei)',
  });

  final String id;
  final String gunungId;

  /// "A", "B", atau "C" — selalu ditampilkan bersama warnanya.
  final String kode;
  final String nama;
  final Basecamp basecamp;
  final String deskripsi;

  /// Label singkat, mis. "Rute Favorit".
  final String label;
  final double jarakKm;
  final int elevasiNaik;
  final String waktu;
  final String ritme;
  final String mataAir;
  final int jumlahSumberAir;
  final int kemiringan;
  final String kemiringanLabel;
  final String kesulitan;
  final String grade;
  final String batasSinyal;
  final String rekomendasiProfil;
  final String rekomendasiDeskripsi;
  final List<PosPendakian> pos;
  final List<TitikElevasi> profil;

  /// Garis jalur basecamp → puncak (WGS84).
  final List<LatLon> geometri;

  /// true bila geometri berasal dari survei GPS / GPX terverifikasi.
  /// Peringatan keluar jalur hanya aktif untuk jalur terverifikasi.
  final bool terverifikasi;
  final String sumber;

  String get namaLengkap => 'Jalur $nama';
}
