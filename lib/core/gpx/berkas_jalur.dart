import 'package:xml/xml.dart';

import '../geo/geo.dart';
import 'gpx.dart';

/// Isi berkas jalur yang sudah dibaca: garis + titik penting (waypoint).
class BerkasJalur {
  const BerkasJalur({required this.nama, required this.titik, required this.waypoint});

  final String? nama;
  final List<TitikGpx> titik;
  final List<WaypointGpx> waypoint;
}

/// Membaca berkas jalur dari aplikasi lain (Strava, Wikiloc, AllTrails, Gaia GPS, Garmin,
/// Google Earth, ...). Mendukung GPX (track/route + waypoint) dan KML (LineString/gx:Track + Point).
abstract final class BacaBerkasJalur {
  /// Melempar [FormatException] bila berkas bukan GPX/KML atau tidak berisi garis jalur.
  static BerkasJalur baca(String isi) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(isi);
    } on XmlException {
      throw const FormatException('Berkas bukan GPX atau KML yang valid.');
    }
    final akar = doc.rootElement.name.local.toLowerCase();
    final hasil = switch (akar) {
      'gpx' => _gpx(doc),
      'kml' => _kml(doc),
      _ => throw const FormatException('Format tidak dikenali. Gunakan berkas .gpx atau .kml.'),
    };
    if (hasil.titik.length < 2) {
      throw const FormatException('Berkas tidak berisi garis jalur (track/route).');
    }
    return hasil;
  }

  static BerkasJalur _gpx(XmlDocument doc) {
    final g = Gpx.parse(doc.toXmlString());
    final wpt = <WaypointGpx>[];
    for (final e in doc.findAllElements('wpt')) {
      final lat = double.tryParse(e.getAttribute('lat') ?? '');
      final lon = double.tryParse(e.getAttribute('lon') ?? '');
      if (lat == null || lon == null) continue;
      wpt.add(
        WaypointGpx(
          LatLon(lat, lon),
          (e.getElement('name')?.innerText.trim()).nonKosong ?? 'Titik ${wpt.length + 1}',
          elevasi: double.tryParse(e.getElement('ele')?.innerText ?? ''),
          catatan: e.getElement('desc')?.innerText ?? e.getElement('sym')?.innerText,
        ),
      );
    }
    return BerkasJalur(nama: g.nama?.trim().nonKosong, titik: g.titik, waypoint: wpt);
  }

  static BerkasJalur _kml(XmlDocument doc) {
    String? nama = doc.findAllElements('Document').firstOrNull?.getElement('name')?.innerText.trim();
    final titik = <TitikGpx>[];
    final wpt = <WaypointGpx>[];

    for (final pm in doc.findAllElements('Placemark')) {
      final namaPm = pm.getElement('name')?.innerText.trim();
      // Garis: LineString biasa.
      for (final ls in pm.findAllElements('LineString')) {
        final koordinat = ls.getElement('coordinates')?.innerText ?? '';
        titik.addAll(_koordinatKml(koordinat));
        nama ??= namaPm;
      }
      // Garis: gx:Track (Google Earth / My Tracks) — <gx:coord>lon lat ele</gx:coord>.
      for (final tr in pm.findAllElements('Track', namespaceUri: '*')) {
        for (final c in tr.findAllElements('coord', namespaceUri: '*')) {
          final b = c.innerText.trim().split(RegExp(r'\s+'));
          final lon = double.tryParse(b.isNotEmpty ? b[0] : '');
          final lat = double.tryParse(b.length > 1 ? b[1] : '');
          if (lat == null || lon == null) continue;
          titik.add(TitikGpx(LatLon(lat, lon), elevasi: b.length > 2 ? double.tryParse(b[2]) : null));
        }
        nama ??= namaPm;
      }
      // Titik penting: Point.
      final point = pm.findAllElements('Point').firstOrNull;
      if (point != null) {
        final t = _koordinatKml(point.getElement('coordinates')?.innerText ?? '');
        if (t.isNotEmpty) {
          wpt.add(
            WaypointGpx(
              t.first.titik,
              namaPm.nonKosong ?? 'Titik ${wpt.length + 1}',
              elevasi: t.first.elevasi,
              catatan: pm.getElement('description')?.innerText,
            ),
          );
        }
      }
    }
    return BerkasJalur(nama: nama.nonKosong, titik: titik, waypoint: wpt);
  }

  /// "lon,lat,ele lon,lat,ele ..." → titik.
  static List<TitikGpx> _koordinatKml(String s) => [
    for (final bagian in s.trim().split(RegExp(r'\s+')))
      if (bagian.contains(',')) ?_satu(bagian),
  ];

  static TitikGpx? _satu(String bagian) {
    final b = bagian.split(',');
    final lon = double.tryParse(b[0]);
    final lat = double.tryParse(b.length > 1 ? b[1] : '');
    if (lat == null || lon == null) return null;
    return TitikGpx(LatLon(lat, lon), elevasi: b.length > 2 ? double.tryParse(b[2]) : null);
  }
}

extension on String? {
  String? get nonKosong => (this == null || this!.trim().isEmpty) ? null : this!.trim();
}
