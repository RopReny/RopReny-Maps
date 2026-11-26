import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/geo/geo.dart';
import 'package:ropreny_maps/core/gpx/gpx.dart';

void main() {
  test('GPX: buat lalu baca kembali menghasilkan titik yang sama', () {
    final titik = [
      TitikGpx(const LatLon(-5.261, 119.9205), elevasi: 1450, waktu: DateTime.utc(2026, 11, 20, 7)),
      TitikGpx(const LatLon(-5.27, 119.923), elevasi: 1620, waktu: DateTime.utc(2026, 11, 20, 8)),
    ];
    final xml = Gpx.buat(
      nama: 'Uji Lembanna',
      titik: titik,
      waypoint: const [WaypointGpx(LatLon(-5.279, 119.926), 'Mata air', elevasi: 1975)],
    );
    final hasil = Gpx.parse(xml);
    expect(hasil.nama, 'Uji Lembanna');
    expect(hasil.titik, hasLength(2));
    expect(hasil.titik.first.titik, const LatLon(-5.261, 119.9205));
    expect(hasil.titik.last.elevasi, 1620);
  });

  test('GPX: rtept dipakai bila tidak ada trkpt', () {
    const xml = '<gpx><rte><name>R</name><rtept lat="1" lon="2"/><rtept lat="3" lon="4"/></rte></gpx>';
    expect(Gpx.parse(xml).titik, hasLength(2));
  });
}
