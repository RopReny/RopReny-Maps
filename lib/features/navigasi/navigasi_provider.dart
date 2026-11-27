import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/geo.dart';
import '../../core/sensors/sensor_services.dart';
import '../../data/db/database.dart';
import '../../data/models/jalur.dart';
import '../../data/providers.dart';
import '../jalur/rencana_state.dart';
import '../profil/pengaturan_state.dart';
import 'rekaman_notifier.dart';
import 'sensor_providers.dart';

const gunungAktifDefault = 'bawakaraeng';

/// Pos di jalur aktif beserta posisinya sepanjang garis (m dari awal).
typedef PosDiJalur = ({PosPendakian pos, double sepanjangM});

/// Jalur yang sedang dinavigasi (sudah dibalik bila sedang turun).
class JalurAktif {
  JalurAktif({required this.jalur, required this.garis, required this.turun})
    : panjangM = Geo.panjang(garis),
      pos = _petakanPos(jalur, garis, turun);

  final Jalur jalur;
  final List<LatLon> garis;
  final bool turun;
  final double panjangM;
  final List<PosDiJalur> pos;

  bool get terverifikasi => jalur.terverifikasi;

  static List<PosDiJalur> _petakanPos(Jalur j, List<LatLon> garis, bool turun) {
    final daftar = <PosDiJalur>[
      for (final p in (turun ? j.pos.reversed : j.pos))
        if (p.lokasi != null) (pos: p, sepanjangM: Geo.proyeksi(p.lokasi!, garis).sepanjang),
    ];
    daftar.sort((a, b) => a.sepanjangM.compareTo(b.sepanjangM));
    return daftar;
  }
}

/// GPX yang diimpor menggantikan geometri jalur bawaan dan dianggap terverifikasi.
final jalurImporProvider = StreamProvider<List<JalurImporData>>((ref) => ref.watch(databaseProvider).semuaJalurImpor());

List<LatLon> parseTitikImpor(String s) => [
  for (final bagian in s.split(';'))
    if (bagian.isNotEmpty) LatLon(double.parse(bagian.split(',')[0]), double.parse(bagian.split(',')[1])),
];

/// Jalur bawaan + pengganti dari GPX impor (bila ada).
final jalurLengkapProvider = Provider.family<Jalur?, String>((ref, id) {
  final dasar = ref.watch(jalurProvider(id));
  if (dasar == null) return null;
  final impor = ref.watch(jalurImporProvider).value?.where((j) => j.jalurId == id).firstOrNull;
  if (impor == null) return dasar;
  return Jalur(
    id: dasar.id,
    gunungId: dasar.gunungId,
    kode: dasar.kode,
    nama: dasar.nama,
    basecamp: dasar.basecamp,
    deskripsi: dasar.deskripsi,
    label: dasar.label,
    jarakKm: dasar.jarakKm,
    elevasiNaik: dasar.elevasiNaik,
    waktu: dasar.waktu,
    ritme: dasar.ritme,
    mataAir: dasar.mataAir,
    jumlahSumberAir: dasar.jumlahSumberAir,
    kemiringan: dasar.kemiringan,
    kemiringanLabel: dasar.kemiringanLabel,
    kesulitan: dasar.kesulitan,
    grade: dasar.grade,
    batasSinyal: dasar.batasSinyal,
    rekomendasiProfil: dasar.rekomendasiProfil,
    rekomendasiDeskripsi: dasar.rekomendasiDeskripsi,
    pos: dasar.pos,
    profil: dasar.profil,
    geometri: parseTitikImpor(impor.titik),
    terverifikasi: true,
    sumber: 'GPX: ${impor.nama}',
  );
});

final jalurAktifProvider = Provider<JalurAktif?>((ref) {
  // Tanpa rencana tidak ada jalur aktif: pendaki harus memilih jalurnya sendiri.
  final rencana = ref.watch(rencanaProvider);
  if (rencana == null) return null;
  // Sedang membuka peta gunung lain tanpa jalur: jangan pakai jalur rencana (bisa memicu peringatan palsu).
  if (ref.watch(gunungPetaProvider) != null) return null;
  final sudahPuncak = ref.watch(rekamanProvider.select((r) => r.sudahPuncak));
  final id = sudahPuncak ? rencana.turunId : rencana.naikId;
  final jalur = ref.watch(jalurLengkapProvider(id));
  if (jalur == null || jalur.geometri.length < 2) return null;
  return JalurAktif(
    jalur: jalur,
    garis: sudahPuncak ? jalur.geometri.reversed.toList() : jalur.geometri,
    turun: sudahPuncak,
  );
});

/// Keadaan navigasi saat ini terhadap jalur aktif.
class NavState {
  const NavState({
    required this.posisi,
    required this.jalur,
    required this.jarakKeJalurM,
    required this.sepanjangM,
    required this.titikTerdekat,
    this.posSebelum,
    this.posBerikut,
    this.jarakKePosM,
    this.naikKePosM,
    this.etaKePos,
    this.bearingKePos,
    this.percabanganDepan,
    this.jarakKePercabanganM,
  });

  final PosisiGps posisi;
  final JalurAktif jalur;
  final double jarakKeJalurM;
  final double sepanjangM;
  final LatLon titikTerdekat;
  final PosDiJalur? posSebelum;
  final PosDiJalur? posBerikut;
  final double? jarakKePosM;
  final double? naikKePosM;
  final Duration? etaKePos;
  final double? bearingKePos;
  final PosDiJalur? percabanganDepan;
  final double? jarakKePercabanganM;

  double get persen => jalur.panjangM == 0 ? 0 : (sepanjangM / jalur.panjangM).clamp(0, 1);

  /// Kemajuan dari pos sebelumnya ke pos berikutnya (0–1).
  double get progresSegmen {
    final a = posSebelum?.sepanjangM ?? 0;
    final b = posBerikut?.sepanjangM ?? jalur.panjangM;
    return b <= a ? 1 : ((sepanjangM - a) / (b - a)).clamp(0, 1);
  }
}

final navigasiProvider = Provider<NavState?>((ref) {
  final posisi = ref.watch(posisiProvider).value;
  final jalur = ref.watch(jalurAktifProvider);
  if (posisi == null || jalur == null) return null;
  // Dibaca (bukan di-watch): keduanya berubah karena posisi yang sama, jadi posisi saja pemicunya.
  final rekaman = ref.read(rekamanProvider);
  final elev = ref.read(ketinggianProvider).meter ?? posisi.elevasi;

  final proj = Geo.proyeksi(posisi.titik, jalur.garis);
  final seg = proj.segmen;
  final a = jalur.garis[seg], b = jalur.garis[seg + 1];
  final lenSeg = Geo.jarak(a, b);
  final t = lenSeg == 0 ? 0.0 : (Geo.proyeksi(posisi.titik, [a, b]).sepanjang / lenSeg).clamp(0.0, 1.0);
  final terdekat = LatLon(a.lat + (b.lat - a.lat) * t, a.lon + (b.lon - a.lon) * t);

  PosDiJalur? sebelum, berikut;
  for (final p in jalur.pos) {
    if (p.sepanjangM <= proj.sepanjang + 15) {
      sebelum = p;
    } else {
      berikut ??= p;
    }
  }

  double? jarakPos, naikPos, bearingPos;
  Duration? eta;
  if (berikut != null) {
    jarakPos = berikut.sepanjangM - proj.sepanjang;
    naikPos = elev == null ? null : berikut.pos.elevasi - elev;
    // Arah mengikuti kelokan jalur: bidik titik ±40 m di depan pada jalur, bukan garis lurus ke pos.
    bearingPos = Geo.bearing(
      posisi.titik,
      Geo.titikBidik(
        jalur.garis,
        sepanjang: proj.sepanjang,
        target: berikut.sepanjangM,
        jarakKeGaris: proj.jarakKeGaris,
      ),
    );
    // Kecepatan rata-rata rekaman, atau 4 km/j; ditambah aturan Naismith: +1 menit tiap 10 m naik.
    final v = rekaman.kecepatanRata > 0.3 ? rekaman.kecepatanRata : 1.1;
    final naikDetik = (naikPos ?? 0) > 0 ? naikPos! * 6 : 0;
    eta = Duration(seconds: (jarakPos / v + naikDetik).round());
  }

  PosDiJalur? cabang;
  for (final p in jalur.pos) {
    final jenis = p.pos.jenis;
    if ((jenis == JenisPos.persimpangan || jenis == JenisPos.titikTemu) && p.sepanjangM > proj.sepanjang) {
      cabang = p;
      break;
    }
  }

  return NavState(
    posisi: posisi,
    jalur: jalur,
    jarakKeJalurM: proj.jarakKeGaris,
    sepanjangM: proj.sepanjang,
    titikTerdekat: terdekat,
    posSebelum: sebelum,
    posBerikut: berikut,
    jarakKePosM: jarakPos,
    naikKePosM: naikPos,
    etaKePos: eta,
    bearingKePos: bearingPos,
    percabanganDepan: cabang,
    jarakKePercabanganM: cabang == null ? null : cabang.sepanjangM - proj.sepanjang,
  );
});

enum JenisPeringatanNav { percabangan, salahJalur, keluarJalur }

class PeringatanNav {
  const PeringatanNav({
    required this.id,
    required this.jenis,
    required this.deviasiM,
    required this.arahKembali,
    this.jalurLain,
    this.percabangan,
    this.jarakPercabanganM,
  });

  final int id;
  final JenisPeringatanNav jenis;
  final double deviasiM;

  /// Azimut menuju titik terdekat di jalur yang benar.
  final double arahKembali;
  final Jalur? jalurLain;
  final PosPendakian? percabangan;
  final double? jarakPercabanganM;

  String get kueri => switch (jenis) {
    JenisPeringatanNav.percabangan => 'percabangan',
    JenisPeringatanNav.salahJalur => 'salah-jalur',
    JenisPeringatanNav.keluarJalur => 'keluar-jalur',
  };
}

/// Memantau navigasi dan memicu peringatan (getar + suara) saat merekam.
final peringatanProvider = NotifierProvider<PeringatanNotifier, PeringatanNav?>(PeringatanNotifier.new);

class PeringatanNotifier extends Notifier<PeringatanNav?> {
  int _id = 0;
  int _beruntunKeluar = 0;
  bool _sedangKeluar = false;
  final _cabangSudah = <String>{};

  @override
  PeringatanNav? build() {
    ref.listen(navigasiProvider, (_, nav) {
      if (nav != null) _periksa(nav);
    });
    return null;
  }

  void tutup() => state = null;

  void _periksa(NavState nav) {
    if (ref.read(rekamanProvider).status != StatusRekam.merekam) return;
    final p = ref.read(pengaturanProvider);

    // Keluar jalur: hanya untuk jalur terverifikasi agar tidak ada alarm palsu dari geometri perkiraan.
    if (p.peringatanKeluarJalur && nav.jalur.terverifikasi) {
      final ambang = p.ambangKeluarJalurM.toDouble();
      // Perhitungkan akurasi GPS agar tidak memicu di hutan lebat.
      final keluar = nav.jarakKeJalurM - nav.posisi.akurasi / 2 > ambang;
      _beruntunKeluar = keluar ? _beruntunKeluar + 1 : 0;
      if (!_sedangKeluar && _beruntunKeluar >= 3) {
        _sedangKeluar = true;
        final lain = _jalurLainTerdekat(nav);
        _picu(
          PeringatanNav(
            id: ++_id,
            jenis: lain == null ? JenisPeringatanNav.keluarJalur : JenisPeringatanNav.salahJalur,
            deviasiM: nav.jarakKeJalurM,
            arahKembali: Geo.bearing(nav.posisi.titik, nav.titikTerdekat),
            jalurLain: lain,
            percabangan: nav.posSebelum?.pos,
          ),
        );
        return;
      }
      if (_sedangKeluar && nav.jarakKeJalurM < ambang * 0.6) _sedangKeluar = false;
    }

    // Percabangan di depan, sekali per titik.
    final cabang = nav.percabanganDepan;
    final jarak = nav.jarakKePercabanganM;
    if (p.peringatanPercabangan && cabang != null && jarak != null && jarak <= p.jarakPercabanganM) {
      final kunci = '${nav.jalur.jalur.id}:${cabang.pos.nama}:${nav.jalur.turun}';
      if (_cabangSudah.add(kunci)) {
        _picu(
          PeringatanNav(
            id: ++_id,
            jenis: JenisPeringatanNav.percabangan,
            deviasiM: nav.jarakKeJalurM,
            arahKembali: nav.bearingKePos ?? 0,
            percabangan: cabang.pos,
            jarakPercabanganM: jarak,
          ),
        );
      }
    }
  }

  Jalur? _jalurLainTerdekat(NavState nav) {
    final semua = ref.read(jalurGunungProvider(nav.jalur.jalur.gunungId));
    for (final j in semua) {
      if (j.id == nav.jalur.jalur.id) continue;
      final lengkap = ref.read(jalurLengkapProvider(j.id)) ?? j;
      if (lengkap.geometri.length > 1 && Geo.proyeksi(nav.posisi.titik, lengkap.geometri).jarakKeGaris < 30) {
        return lengkap;
      }
    }
    return null;
  }

  void _picu(PeringatanNav p) {
    state = p;
    ref.read(rekamanProvider.notifier).catatPeringatan();
    unawaited(_getar());
  }

  Future<void> _getar() async {
    for (var i = 0; i < 3; i++) {
      await HapticFeedback.vibrate();
      await SystemSound.play(SystemSoundType.alert);
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
  }
}
