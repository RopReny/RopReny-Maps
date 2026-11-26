import 'geo.dart';

/// Format tampilan koordinat yang bisa dipilih di Pengaturan.
enum FormatKoordinat {
  dms('DMS'),
  desimal('Desimal'),
  utm('UTM');

  const FormatKoordinat(this.label);

  final String label;
}

/// Format koordinat dua baris sesuai pengaturan (DMS / desimal / UTM).
String formatKoordinat(LatLon p, FormatKoordinat f) => switch (f) {
  FormatKoordinat.dms => '${Geo.dms(p.lat, lintang: true)}\n${Geo.dms(p.lon, lintang: false)}',
  FormatKoordinat.desimal => '${p.lat.toStringAsFixed(5)}\n${p.lon.toStringAsFixed(5)}',
  FormatKoordinat.utm => Geo.utm(p).replaceFirst(' ', '\n'),
};
