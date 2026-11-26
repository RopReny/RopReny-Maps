import 'dart:math' as math;

/// Titik lintang/bujur (derajat, WGS84).
class LatLon {
  const LatLon(this.lat, this.lon);

  final double lat;
  final double lon;

  @override
  bool operator ==(Object other) => other is LatLon && other.lat == lat && other.lon == lon;

  @override
  int get hashCode => Object.hash(lat, lon);

  @override
  String toString() => 'LatLon($lat, $lon)';
}

/// Perhitungan geodesi sederhana untuk navigasi pendakian (akurat < 1% pada jarak beberapa km).
abstract final class Geo {
  static const _r = 6371008.8; // jari-jari bumi rata-rata (m)

  static double _rad(double d) => d * math.pi / 180;
  static double _deg(double r) => r * 180 / math.pi;

  /// Jarak haversine dalam meter.
  static double jarak(LatLon a, LatLon b) {
    final dLat = _rad(b.lat - a.lat);
    final dLon = _rad(b.lon - a.lon);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(a.lat)) * math.cos(_rad(b.lat)) * math.pow(math.sin(dLon / 2), 2);
    return 2 * _r * math.asin(math.min(1, math.sqrt(h)));
  }

  /// Azimut awal dari [a] ke [b], 0–360° dari utara sejati.
  static double bearing(LatLon a, LatLon b) {
    final y = math.sin(_rad(b.lon - a.lon)) * math.cos(_rad(b.lat));
    final x =
        math.cos(_rad(a.lat)) * math.sin(_rad(b.lat)) -
        math.sin(_rad(a.lat)) * math.cos(_rad(b.lat)) * math.cos(_rad(b.lon - a.lon));
    return (_deg(math.atan2(y, x)) + 360) % 360;
  }

  /// Panjang total polyline (m).
  static double panjang(List<LatLon> garis) {
    var t = 0.0;
    for (var i = 1; i < garis.length; i++) {
      t += jarak(garis[i - 1], garis[i]);
    }
    return t;
  }

  /// Titik pada [garis] sejauh [jarak] meter dari titik pertama (dijepit ke ujung garis).
  static LatLon titikPada(List<LatLon> garis, double jarak) {
    if (jarak <= 0) return garis.first;
    var sisa = jarak;
    for (var i = 0; i < garis.length - 1; i++) {
      final a = garis[i], b = garis[i + 1];
      final d = Geo.jarak(a, b);
      if (sisa <= d) {
        final t = d == 0 ? 0.0 : sisa / d;
        return LatLon(a.lat + (b.lat - a.lat) * t, a.lon + (b.lon - a.lon) * t);
      }
      sisa -= d;
    }
    return garis.last;
  }

  /// Potongan [garis] di antara jarak [dari] dan [ke] (m dari awal garis); urutan mengikuti dari → ke.
  static List<LatLon> potong(List<LatLon> garis, double dari, double ke) {
    final mundur = ke < dari;
    final (s0, s1) = mundur ? (ke, dari) : (dari, ke);
    final hasil = <LatLon>[titikPada(garis, s0)];
    var tempuh = 0.0;
    for (var i = 1; i < garis.length; i++) {
      tempuh += jarak(garis[i - 1], garis[i]);
      if (tempuh > s0 && tempuh < s1) hasil.add(garis[i]);
    }
    hasil.add(titikPada(garis, s1));
    return mundur ? hasil.reversed.toList() : hasil;
  }

  /// Titik bidik untuk berjalan menyusuri [garis] dari posisi berjarak [sepanjang] menuju [target]
  /// (jarak sepanjang garis): ±[pandang] meter di depan, tidak melewati target.
  /// Bila pendaki jauh dari garis (> [ambangLuar] m), bidik titik terdekat pada garis dulu.
  static LatLon titikBidik(
    List<LatLon> garis, {
    required double sepanjang,
    required double target,
    required double jarakKeGaris,
    double pandang = 40,
    double ambangLuar = 60,
  }) {
    if (jarakKeGaris > ambangLuar) return titikPada(garis, sepanjang);
    final arah = target >= sepanjang ? 1 : -1;
    final s = sepanjang + arah * pandang;
    return titikPada(garis, arah > 0 ? (s > target ? target : s) : (s < target ? target : s));
  }

  /// Proyeksi titik ke polyline: jarak tegak lurus terdekat (m) dan
  /// jarak sepanjang garis dari titik awal ke proyeksi itu (m).
  static ({double jarakKeGaris, double sepanjang, int segmen}) proyeksi(LatLon p, List<LatLon> garis) {
    if (garis.length < 2) {
      return (jarakKeGaris: garis.isEmpty ? double.infinity : jarak(p, garis.first), sepanjang: 0, segmen: 0);
    }
    // Proyeksi ekuirektangular lokal di sekitar p: cukup untuk skala jalur.
    final kx = math.cos(_rad(p.lat)) * _rad(1) * _r;
    final ky = _rad(1) * _r;
    double bx(LatLon q) => (q.lon - p.lon) * kx;
    double by(LatLon q) => (q.lat - p.lat) * ky;

    var terbaik = double.infinity;
    var sepanjangTerbaik = 0.0;
    var segmenTerbaik = 0;
    var kumulatif = 0.0;
    for (var i = 0; i < garis.length - 1; i++) {
      final ax = bx(garis[i]), ay = by(garis[i]);
      final cx = bx(garis[i + 1]), cy = by(garis[i + 1]);
      final dx = cx - ax, dy = cy - ay;
      final len2 = dx * dx + dy * dy;
      var t = len2 == 0 ? 0.0 : ((-ax) * dx + (-ay) * dy) / len2;
      t = t.clamp(0.0, 1.0);
      final px = ax + t * dx, py = ay + t * dy;
      final d = math.sqrt(px * px + py * py);
      final seg = math.sqrt(len2);
      if (d < terbaik) {
        terbaik = d;
        sepanjangTerbaik = kumulatif + t * seg;
        segmenTerbaik = i;
      }
      kumulatif += seg;
    }
    return (jarakKeGaris: terbaik, sepanjang: sepanjangTerbaik, segmen: segmenTerbaik);
  }

  /// Ketinggian dari tekanan udara (hPa) memakai atmosfer standar ISA.
  static double ketinggianBarometrik(double hPa, {double tekananLaut = 1013.25}) =>
      44330.0 * (1 - math.pow(hPa / tekananLaut, 1 / 5.255));

  // ── Format koordinat ─────────────────────────────────────────────

  static String dms(double nilai, {required bool lintang}) {
    final arah = lintang ? (nilai < 0 ? 'S' : 'N') : (nilai < 0 ? 'W' : 'E');
    final a = nilai.abs();
    final d = a.floor();
    final mTotal = (a - d) * 60;
    final m = mTotal.floor();
    final s = (mTotal - m) * 60;
    final dd = d.toString().padLeft(lintang ? 2 : 3, '0');
    return '$dd°${m.toString().padLeft(2, '0')}\'${s.toStringAsFixed(1).padLeft(4, '0')}"$arah';
  }

  static String dmsLengkap(LatLon p) => '${dms(p.lat, lintang: true)} ${dms(p.lon, lintang: false)}';

  static String desimal(LatLon p) => '${p.lat.toStringAsFixed(5)}, ${p.lon.toStringAsFixed(5)}';

  /// Konversi ke UTM (WGS84), mis. "50M 826841 9412360".
  static String utm(LatLon p) {
    const a = 6378137.0, f = 1 / 298.257223563, k0 = 0.9996;
    final e2 = f * (2 - f);
    final ep2 = e2 / (1 - e2);
    final zona = ((p.lon + 180) / 6).floor() + 1;
    final lon0 = _rad((zona - 1) * 6 - 180 + 3);
    final lat = _rad(p.lat), lon = _rad(p.lon);
    final n = a / math.sqrt(1 - e2 * math.pow(math.sin(lat), 2));
    final t = math.pow(math.tan(lat), 2).toDouble();
    final c = ep2 * math.pow(math.cos(lat), 2);
    final aa = math.cos(lat) * (lon - lon0);
    final m =
        a *
        ((1 - e2 / 4 - 3 * e2 * e2 / 64 - 5 * e2 * e2 * e2 / 256) * lat -
            (3 * e2 / 8 + 3 * e2 * e2 / 32 + 45 * e2 * e2 * e2 / 1024) * math.sin(2 * lat) +
            (15 * e2 * e2 / 256 + 45 * e2 * e2 * e2 / 1024) * math.sin(4 * lat) -
            (35 * e2 * e2 * e2 / 3072) * math.sin(6 * lat));
    final x =
        k0 *
            n *
            (aa +
                (1 - t + c) * math.pow(aa, 3) / 6 +
                (5 - 18 * t + t * t + 72 * c - 58 * ep2) * math.pow(aa, 5) / 120) +
        500000;
    var y =
        k0 *
        (m +
            n *
                math.tan(lat) *
                (aa * aa / 2 +
                    (5 - t + 9 * c + 4 * c * c) * math.pow(aa, 4) / 24 +
                    (61 - 58 * t + t * t + 600 * c - 330 * ep2) * math.pow(aa, 6) / 720));
    if (p.lat < 0) y += 10000000;
    const huruf = 'CDEFGHJKLMNPQRSTUVWXX';
    final band = huruf[((p.lat + 80) / 8).floor().clamp(0, 20)];
    return '$zona$band ${x.round()} ${y.round()}';
  }
}
