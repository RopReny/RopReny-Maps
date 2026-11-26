import 'dart:math' as math;

import 'geo.dart';

/// Waktu terbit & terbenam matahari, dihitung offline (algoritme NOAA / Almanac).
/// Akurasi ±1–2 menit — cukup untuk perencanaan pendakian.
abstract final class Matahari {
  /// Terbit & terbenam pada [tanggal] (waktu lokal perangkat) di [lokasi].
  /// Null bila matahari tidak terbit/terbenam (kutub) — tidak terjadi di Indonesia.
  static ({DateTime terbit, DateTime terbenam})? hari(LatLon lokasi, DateTime tanggal) {
    final terbit = _hitung(lokasi, tanggal, terbit: true);
    final terbenam = _hitung(lokasi, tanggal, terbit: false);
    if (terbit == null || terbenam == null) return null;
    return (terbit: terbit, terbenam: terbenam);
  }

  // Zenit resmi 90°50' (refraksi + jari-jari piringan matahari).
  static const _zenit = 90.833;

  static double _rad(double d) => d * math.pi / 180;
  static double _deg(double r) => r * 180 / math.pi;

  static DateTime? _hitung(LatLon p, DateTime tanggal, {required bool terbit}) {
    final awalTahun = DateTime.utc(tanggal.year);
    final n = DateTime.utc(tanggal.year, tanggal.month, tanggal.day).difference(awalTahun).inDays + 1;
    final jamBujur = p.lon / 15;
    final t = n + ((terbit ? 6 : 18) - jamBujur) / 24;

    final m = 0.9856 * t - 3.289; // anomali rata-rata
    var l = m + 1.916 * math.sin(_rad(m)) + 0.020 * math.sin(_rad(2 * m)) + 282.634; // bujur sejati
    l = (l % 360 + 360) % 360;

    var ra = _deg(math.atan(0.91764 * math.tan(_rad(l))));
    ra = (ra % 360 + 360) % 360;
    ra += (l / 90).floor() * 90 - (ra / 90).floor() * 90; // kuadran sama dengan L
    ra /= 15;

    final sinDek = 0.39782 * math.sin(_rad(l));
    final cosDek = math.cos(math.asin(sinDek));
    final cosH = (math.cos(_rad(_zenit)) - sinDek * math.sin(_rad(p.lat))) / (cosDek * math.cos(_rad(p.lat)));
    if (cosH > 1 || cosH < -1) return null;

    var h = terbit ? 360 - _deg(math.acos(cosH)) : _deg(math.acos(cosH));
    h /= 15;
    final waktuLokalMatahari = h + ra - 0.06571 * t - 6.622;
    final utJam = ((waktuLokalMatahari - jamBujur) % 24 + 24) % 24;

    final utc = DateTime.utc(tanggal.year, tanggal.month, tanggal.day).add(Duration(seconds: (utJam * 3600).round()));
    // Hasil dalam zona waktu perangkat; geser ke tanggal yang diminta bila melewati tengah malam.
    var lokal = utc.toLocal();
    final hariMinta = DateTime(tanggal.year, tanggal.month, tanggal.day);
    final hariHasil = DateTime(lokal.year, lokal.month, lokal.day);
    final selisih = hariMinta.difference(hariHasil).inDays;
    if (selisih != 0) lokal = lokal.add(Duration(days: selisih));
    return lokal;
  }
}
