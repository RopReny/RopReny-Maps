import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/geo/geo.dart';

void main() {
  const puncak = LatLon(-5.3173, 119.944);

  test('jarak haversine: 0,01° lintang ≈ 1.112 m', () {
    expect(Geo.jarak(puncak, const LatLon(-5.3073, 119.944)), closeTo(1112, 3));
  });

  test('bearing ke utara 0°, ke timur 90°', () {
    expect(Geo.bearing(puncak, const LatLon(-5.30, 119.944)), closeTo(0, 0.5));
    expect(Geo.bearing(puncak, const LatLon(-5.3173, 119.96)), closeTo(90, 0.5));
  });

  test('proyeksi ke polyline: jarak tegak lurus & sepanjang garis', () {
    const garis = [LatLon(-5.30, 119.90), LatLon(-5.30, 119.92)];
    // 0,001° di selatan titik tengah garis ≈ 111 m dari garis
    final r = Geo.proyeksi(const LatLon(-5.301, 119.91), garis);
    expect(r.jarakKeGaris, closeTo(111, 2));
    expect(r.sepanjang, closeTo(Geo.panjang(garis) / 2, 5));
  });

  test('format DMS & UTM', () {
    expect(Geo.dms(-5.31169, lintang: true), '05°18\'42.1"S');
    expect(Geo.dms(119.94122, lintang: false), '119°56\'28.4"E');
    // Bawakaraeng berada di zona UTM 50M (belahan selatan)
    expect(Geo.utm(puncak), startsWith('50M '));
  });

  test('ketinggian barometrik: 772 hPa ≈ 2.250 m', () {
    expect(Geo.ketinggianBarometrik(772), closeTo(2250, 30));
  });
}
