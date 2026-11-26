import 'package:url_launcher/url_launcher.dart';

import '../geo/geo.dart';

/// Membuka petunjuk arah berkendara (mengikuti jalan raya) ke [tujuan] di aplikasi peta
/// pengguna — Google Maps bila terpasang, selain itu peramban.
/// Perlu internet; dipakai untuk perjalanan kota → basecamp, bukan di jalur pendakian.
Future<bool> bukaRuteJalan(LatLon tujuan) => launchUrl(uriRuteJalan(tujuan), mode: LaunchMode.externalApplication);

/// Tautan Google Maps Directions (lintas platform): asal = lokasi pengguna saat ini.
Uri uriRuteJalan(LatLon tujuan) => Uri.https('www.google.com', '/maps/dir/', {
  'api': '1',
  'destination': '${tujuan.lat.toStringAsFixed(6)},${tujuan.lon.toStringAsFixed(6)}',
  'travelmode': 'driving',
});
