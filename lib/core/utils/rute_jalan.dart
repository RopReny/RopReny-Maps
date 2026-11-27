import 'package:url_launcher/url_launcher.dart';

import '../geo/geo.dart';

/// Membuka petunjuk arah berkendara (mengikuti jalan raya) dari [asal] ke [tujuan] di aplikasi peta
/// pengguna — Google Maps bila terpasang, selain itu peramban.
/// Perlu internet; dipakai untuk perjalanan kota → basecamp, bukan di jalur pendakian.
Future<bool> bukaRuteJalan(LatLon tujuan, {LatLon? asal}) =>
    launchUrl(uriRuteJalan(tujuan, asal: asal), mode: LaunchMode.externalApplication);

String _koordinat(LatLon p) => '${p.lat.toStringAsFixed(6)},${p.lon.toStringAsFixed(6)}';

/// Tautan Google Maps Directions (lintas platform). [asal] = koordinat GPS ponsel dari aplikasi ini;
/// tanpa asal, Google Maps menebak sendiri lokasi pengguna (gagal bila ia tak punya izin lokasi / di peramban).
Uri uriRuteJalan(LatLon tujuan, {LatLon? asal}) => Uri.https('www.google.com', '/maps/dir/', {
  'api': '1',
  if (asal != null) 'origin': _koordinat(asal),
  'destination': _koordinat(tujuan),
  'travelmode': 'driving',
});
