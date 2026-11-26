import 'package:xml/xml.dart';

import '../geo/geo.dart';

class TitikGpx {
  const TitikGpx(this.titik, {this.elevasi, this.waktu});

  final LatLon titik;
  final double? elevasi;
  final DateTime? waktu;
}

class WaypointGpx {
  const WaypointGpx(this.titik, this.nama, {this.elevasi, this.catatan});

  final LatLon titik;
  final String nama;
  final double? elevasi;
  final String? catatan;
}

/// Impor/ekspor GPX 1.1 (PRD: berbagi rute dengan aplikasi lain & anggota rombongan).
abstract final class Gpx {
  /// Membaca titik lintasan dari `trkpt`, atau `rtept` bila tidak ada track.
  static ({String? nama, List<TitikGpx> titik}) parse(String isi) {
    final doc = XmlDocument.parse(isi);
    String? nama = doc.findAllElements('trk').firstOrNull?.getElement('name')?.innerText;
    nama ??= doc.findAllElements('rte').firstOrNull?.getElement('name')?.innerText;
    nama ??= doc.findAllElements('metadata').firstOrNull?.getElement('name')?.innerText;

    var el = doc.findAllElements('trkpt').toList();
    if (el.isEmpty) el = doc.findAllElements('rtept').toList();
    final titik = <TitikGpx>[];
    for (final e in el) {
      final lat = double.tryParse(e.getAttribute('lat') ?? '');
      final lon = double.tryParse(e.getAttribute('lon') ?? '');
      if (lat == null || lon == null) continue;
      titik.add(
        TitikGpx(
          LatLon(lat, lon),
          elevasi: double.tryParse(e.getElement('ele')?.innerText ?? ''),
          waktu: DateTime.tryParse(e.getElement('time')?.innerText ?? ''),
        ),
      );
    }
    return (nama: nama, titik: titik);
  }

  /// Menyederhanakan lintasan (buang titik yang lebih dekat dari [jarakMinM]) agar ringan disimpan.
  static List<TitikGpx> sederhanakan(List<TitikGpx> titik, {double jarakMinM = 5}) {
    if (titik.length < 3) return titik;
    final hasil = [titik.first];
    for (final t in titik.skip(1)) {
      if (Geo.jarak(hasil.last.titik, t.titik) >= jarakMinM) hasil.add(t);
    }
    if (hasil.last != titik.last) hasil.add(titik.last);
    return hasil;
  }

  static String buat({required String nama, required List<TitikGpx> titik, List<WaypointGpx> waypoint = const []}) {
    final b = XmlBuilder();
    b.processing('xml', 'version="1.0" encoding="UTF-8"');
    b.element(
      'gpx',
      attributes: {'version': '1.1', 'creator': 'RopReny Maps', 'xmlns': 'http://www.topografix.com/GPX/1/1'},
      nest: () {
        b.element('metadata', nest: () => b.element('name', nest: nama));
        for (final w in waypoint) {
          b.element(
            'wpt',
            attributes: {'lat': '${w.titik.lat}', 'lon': '${w.titik.lon}'},
            nest: () {
              if (w.elevasi != null) b.element('ele', nest: w.elevasi!.toStringAsFixed(1));
              b.element('name', nest: w.nama);
              if (w.catatan != null && w.catatan!.isNotEmpty) b.element('desc', nest: w.catatan);
            },
          );
        }
        b.element(
          'trk',
          nest: () {
            b.element('name', nest: nama);
            b.element(
              'trkseg',
              nest: () {
                for (final t in titik) {
                  b.element(
                    'trkpt',
                    attributes: {'lat': '${t.titik.lat}', 'lon': '${t.titik.lon}'},
                    nest: () {
                      if (t.elevasi != null) b.element('ele', nest: t.elevasi!.toStringAsFixed(1));
                      if (t.waktu != null) b.element('time', nest: t.waktu!.toUtc().toIso8601String());
                    },
                  );
                }
              },
            );
          },
        );
      },
    );
    return b.buildDocument().toXmlString(pretty: true);
  }
}
