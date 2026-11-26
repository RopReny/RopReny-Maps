import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/geo.dart';
import 'navigasi_provider.dart';
import 'rekaman_notifier.dart';
import 'sensor_providers.dart';

/// Tujuan navigasi bebas (di luar urutan pos jalur).
sealed class TujuanNav {
  const TujuanNav();

  String get nama;
}

/// Menuju satu titik (waypoint pribadi, dll.) — arah & jarak garis lurus.
/// Cocok di medan terbuka; untuk pos jalur pakai [TujuanJalur].
class TujuanTitik extends TujuanNav {
  const TujuanTitik(this.nama, this.titik);

  @override
  final String nama;
  final LatLon titik;
}

/// Menuju pos pada jalur aktif dengan menyusuri garis jalur (mengikuti kelokan), maju atau mundur.
class TujuanJalur extends TujuanNav {
  const TujuanJalur(this.nama);

  /// Nama pos (dicocokkan dengan pos di jalur aktif).
  @override
  final String nama;
}

/// Kembali menyusuri jejak rekaman sendiri sampai titik mulai rekam ("TracBack").
class TujuanJejak extends TujuanNav {
  const TujuanJejak();

  @override
  String get nama => 'Titik awal rekaman';
}

final tujuanProvider = NotifierProvider<TujuanNotifier, TujuanNav?>(TujuanNotifier.new);

class TujuanNotifier extends Notifier<TujuanNav?> {
  @override
  TujuanNav? build() => null;

  void atur(TujuanNav t) => state = t;
  void hapus() => state = null;
}

/// Keadaan navigasi ke tujuan bebas.
class NavTujuan {
  const NavTujuan({
    required this.tujuan,
    required this.posisi,
    required this.arahKe,
    required this.jarakM,
    required this.bearing,
    required this.eta,
    required this.diLuarGarisM,
    required this.garisPandu,
    required this.akhir,
  });

  final TujuanNav tujuan;
  final LatLon posisi;

  /// Titik yang sedang dibidik sekarang (±40 m di depan pada jalur/jejak, atau titik tujuan).
  final LatLon arahKe;

  /// Sisa jarak sampai tujuan akhir — menyusuri jalur/jejak bila tujuannya jalur/jejak.
  final double jarakM;
  final double bearing;
  final Duration eta;

  /// Jarak pendaki ke garis jalur/jejak yang disusuri (m); 0 untuk tujuan titik.
  final double diLuarGarisM;

  /// Garis panduan untuk digambar di peta: dari posisi sampai tujuan (mengikuti jalur/jejak).
  final List<LatLon> garisPandu;

  /// Titik tujuan akhir.
  final LatLon akhir;

  bool get sampai => jarakM <= 25;

  /// Mengikuti garis (jalur/jejak), bukan garis lurus.
  bool get menyusuri => tujuan is! TujuanTitik;
}

/// Lebih jauh dari ini, pendaki diarahkan kembali ke garis jalur/jejak dulu.
const ambangLuarGarisM = 60.0;

/// Kompatibilitas: titik pada garis sejauh [jarak] meter (lihat [Geo.titikPada]).
LatLon titikPadaGaris(List<LatLon> garis, double jarak) => Geo.titikPada(garis, jarak);

final navTujuanProvider = Provider<NavTujuan?>((ref) {
  final tujuan = ref.watch(tujuanProvider);
  if (tujuan == null) return null;
  final posisi = ref.watch(posisiProvider).value?.titik;
  if (posisi == null) return null;
  final kecepatan = ref.read(rekamanProvider).kecepatanRata;
  final laju = kecepatan > 0.3 ? kecepatan : 1.0; // m/s, cadangan bila belum ada data
  Duration eta(double m) => Duration(seconds: (m / laju).round());

  /// Navigasi menyusuri [garis] dari posisi sekarang ke jarak [target] (m dari awal garis).
  NavTujuan susuri(List<LatLon> garis, double target) {
    final pr = Geo.proyeksi(posisi, garis);
    final bidik = Geo.titikBidik(garis, sepanjang: pr.sepanjang, target: target, jarakKeGaris: pr.jarakKeGaris);
    final sisa = (target - pr.sepanjang).abs() + pr.jarakKeGaris;
    return NavTujuan(
      tujuan: tujuan,
      posisi: posisi,
      arahKe: bidik,
      jarakM: sisa,
      bearing: Geo.bearing(posisi, bidik),
      eta: eta(sisa),
      diLuarGarisM: pr.jarakKeGaris,
      garisPandu: [posisi, ...Geo.potong(garis, pr.sepanjang, target)],
      akhir: Geo.titikPada(garis, target),
    );
  }

  switch (tujuan) {
    case TujuanTitik(:final titik):
      final d = Geo.jarak(posisi, titik);
      return NavTujuan(
        tujuan: tujuan,
        posisi: posisi,
        arahKe: titik,
        jarakM: d,
        bearing: Geo.bearing(posisi, titik),
        eta: eta(d),
        diLuarGarisM: 0,
        garisPandu: [posisi, titik],
        akhir: titik,
      );
    case TujuanJalur(:final nama):
      final jalur = ref.watch(jalurAktifProvider);
      final pos = jalur?.pos.where((p) => p.pos.nama == nama).firstOrNull;
      if (jalur == null || pos == null) return null;
      return susuri(jalur.garis, pos.sepanjangM);
    case TujuanJejak():
      final jejak = ref.watch(rekamanProvider.select((r) => r.jejak));
      if (jejak.length < 2) return null;
      return susuri(jejak, 0);
  }
});
