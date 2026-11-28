import 'dart:convert';
import 'dart:typed_data';

import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

import '../../../core/geo/geo.dart';
import 'penanda_pendaki.dart';

/// Token publik Mapbox, diisi saat build: `--dart-define-from-file=mapbox.env.json`.
/// Kosong → peta tidak tersedia (layar peta menampilkan pratinjau skematik).
const tokenMapbox = String.fromEnvironment('MAPBOX_ACCESS_TOKEN');

bool get mapboxTersedia => tokenMapbox.isNotEmpty;

/// Kotak kamera dari barat Sumatra sampai timur Papua, termasuk pulau terluar.
mb.CameraBoundsOptions batasKameraIndonesia({bool tigaDimensi = false}) =>
    mb.CameraBoundsOptions(
      bounds: mb.CoordinateBounds(
        southwest: mb.Point(coordinates: mb.Position(94.9, -11.1)),
        northeast: mb.Point(coordinates: mb.Position(141.1, 6.2)),
        infiniteBounds: false,
      ),
      minZoom: 4,
      maxZoom: 18,
      maxPitch: tigaDimensi ? 85 : 0,
    );

/// Perantara mesin peta: logika peta (jalur, pos, jejak, pendaki, kamera) ditulis sekali,
/// terpisah dari SDK peta. Lapisan ditulis dalam format style-spec JSON.
abstract class MesinPeta {
  /// Font label teks (tiap penyedia peta punya kumpulan font sendiri).
  List<String> get fontLabel;

  /// Kamera terkini (dibaca sinkron saat menganimasikan penanda).
  double get bearing;
  double get zoom;
  double get pitch;

  Future<void> tambahSumber(String id);
  Future<void> aturData(String id, Map<String, dynamic> featureCollection);
  Future<void> tambahGambar(String id, Uint8List png, double rasio);
  Future<void> tambahLapisan(Map<String, dynamic> spec);

  /// Pindah seketika (dipanggil tiap bingkai saat mengikuti pendaki).
  Future<void> pindahKamera(LatLon p, {double? bearing});

  /// Pindah beranimasi.
  Future<void> animasiKamera(LatLon p, {double? zoom, double? bearing, Duration lama});

  Future<void> zoomRelatif(double delta);
}

// ───────────────────────────── Mapbox ─────────────────────────────

/// Gaya peta satelit Mapbox (citra + jalan & label).
const gayaSatelitMapbox = mb.MapboxStyles.SATELLITE_STREETS;

/// Gaya peta standar Mapbox: topografi luar ruang (kontur, bayangan bukit, jalur pendakian OSM).
const gayaStandarMapbox = mb.MapboxStyles.OUTDOORS;

class MesinMapbox implements MesinPeta {
  MesinMapbox(this.m);

  final mb.MapboxMap m;

  double _bearing = 0, _zoom = 15, _pitch = 0;

  /// Dipanggil dari `onCameraChangeListener` agar posisi kamera bisa dibaca sinkron.
  void kameraBerubah(mb.CameraState s) {
    _bearing = s.bearing;
    _zoom = s.zoom;
    _pitch = s.pitch;
  }

  @override
  List<String> get fontLabel => const ['DIN Pro Medium', 'Arial Unicode MS Regular'];

  @override
  double get bearing => _bearing;
  @override
  double get zoom => _zoom;
  @override
  double get pitch => _pitch;

  static mb.Point _titik(LatLon p) => mb.Point(coordinates: mb.Position(p.lon, p.lat));

  /// Gunung timbul 3D: sumber ketinggian Mapbox + terrain + langit atmosfer.
  Future<void> aktifkan3D({double kelipatan = 1.35}) async {
    await m.addStyleSource(
      'mapbox-dem',
      jsonEncode({
        'type': 'raster-dem',
        'url': 'mapbox://mapbox.mapbox-terrain-dem-v1',
        'tileSize': 512,
        'maxzoom': 14,
      }),
    );
    await m.setStyleTerrain(jsonEncode({'source': 'mapbox-dem', 'exaggeration': kelipatan}));
    try {
      await m.addStyleLayer(
        jsonEncode({
          'id': 'langit',
          'type': 'sky',
          'paint': {
            'sky-type': 'atmosphere',
            'sky-atmosphere-sun': [0.0, 75.0],
            'sky-atmosphere-sun-intensity': 12,
          },
        }),
        null,
      );
    } catch (_) {
      // Langit hanya hiasan; abaikan bila gaya tidak mendukung.
    }
  }

  @override
  Future<void> tambahSumber(String id) => m.addStyleSource(id, jsonEncode({'type': 'geojson', 'data': _kosong}));

  @override
  Future<void> aturData(String id, Map<String, dynamic> fc) => m.setStyleSourceProperty(id, 'data', jsonEncode(fc));

  @override
  Future<void> tambahGambar(String id, Uint8List png, double rasio) => m.addImage(id, rasio, mb.StyleImage.bytes(png));

  @override
  Future<void> tambahLapisan(Map<String, dynamic> spec) => m.addStyleLayer(jsonEncode(spec), null);

  @override
  Future<void> pindahKamera(LatLon p, {double? bearing}) =>
      m.setCamera(mb.CameraOptions(center: _titik(p), bearing: bearing));

  @override
  Future<void> animasiKamera(
    LatLon p, {
    double? zoom,
    double? bearing,
    Duration lama = const Duration(milliseconds: 600),
  }) => m.easeTo(
    mb.CameraOptions(center: _titik(p), zoom: zoom, bearing: bearing),
    mb.MapAnimationOptions(duration: lama.inMilliseconds),
  );

  @override
  Future<void> zoomRelatif(double delta) =>
      m.easeTo(mb.CameraOptions(zoom: _zoom + delta), mb.MapAnimationOptions(duration: 300));
}

const _kosong = <String, dynamic>{'type': 'FeatureCollection', 'features': <dynamic>[]};

// ───────────────────────────── Lapisan bersama ─────────────────────────────

/// Semua lapisan peta jalur, urut dari bawah ke atas, dalam format style-spec (ekspresi).
List<Map<String, dynamic>> lapisanPetaJalur(List<String> font) {
  const bulat = {'line-cap': 'round', 'line-join': 'round'};
  const oranye = '#F57C00';
  final garisType = [
    '==',
    ['geometry-type'],
    'LineString',
  ];
  final titikType = [
    '==',
    ['geometry-type'],
    'Point',
  ];
  Map<String, dynamic> label(double ukuran, List<double> geser) => {
    'text-field': ['get', 'nama'],
    'text-font': font,
    'text-size': ukuran,
    'text-offset': geser,
    'text-anchor': 'top',
    'text-optional': true,
  };
  const halo = {'text-color': '#191C1E', 'text-halo-color': '#FFFFFF', 'text-halo-width': 1.5};
  return [
    // Jalur alternatif: putus-putus, transparan.
    {
      'id': 'jalur-alt',
      'type': 'line',
      'source': 'jalur',
      'filter': [
        '==',
        ['get', 'aktif'],
        false,
      ],
      'layout': {'line-cap': 'round'},
      'paint': {
        'line-color': ['get', 'warna'],
        'line-width': 3.5,
        'line-opacity': 0.7,
        'line-dasharray': [2, 1.5],
      },
    },
    // Jalur aktif: garis tegas dengan tepi putih.
    {
      'id': 'jalur-aktif-tepi',
      'type': 'line',
      'source': 'jalur',
      'filter': [
        '==',
        ['get', 'aktif'],
        true,
      ],
      'layout': bulat,
      'paint': {'line-color': '#FFFFFF', 'line-width': 8},
    },
    {
      'id': 'jalur-aktif',
      'type': 'line',
      'source': 'jalur',
      'filter': [
        '==',
        ['get', 'aktif'],
        true,
      ],
      'layout': bulat,
      'paint': {
        'line-color': ['get', 'warna'],
        'line-width': 5,
      },
    },
    // Jejak rekaman (oranye) + ekornya sampai kaki pendaki.
    {
      'id': 'jejak',
      'type': 'line',
      'source': 'jejak',
      'layout': bulat,
      'paint': {'line-color': oranye, 'line-width': 4.5},
    },
    {
      'id': 'saya-ekor',
      'type': 'line',
      'source': 'saya',
      'filter': garisType,
      'layout': bulat,
      'paint': {'line-color': oranye, 'line-width': 4.5},
    },
    // Garis arah ke tujuan bebas: oranye putus-putus + titik tujuan.
    {
      'id': 'tujuan-garis',
      'type': 'line',
      'source': 'tujuan',
      'filter': garisType,
      'layout': {'line-cap': 'round'},
      'paint': {
        'line-color': oranye,
        'line-width': 3,
        'line-dasharray': [1.5, 1.5],
      },
    },
    {
      'id': 'tujuan-titik',
      'type': 'circle',
      'source': 'tujuan',
      'filter': titikType,
      'paint': {'circle-radius': 9, 'circle-color': oranye, 'circle-stroke-color': '#FFFFFF', 'circle-stroke-width': 3},
    },
    // Ikon titik resmi jalur & titik tandaan pribadi.
    {
      'id': 'pos-ikon',
      'type': 'symbol',
      'source': 'pos',
      'layout': {
        'icon-image': ['get', 'ikon'],
        'icon-allow-overlap': true,
        'icon-ignore-placement': true,
        ...label(12, [0, 1.4]),
      },
      'paint': halo,
    },
    {
      'id': 'waypoint',
      'type': 'symbol',
      'source': 'waypoint',
      'layout': {
        'icon-image': ['get', 'ikon'],
        'icon-anchor': 'bottom',
        'icon-allow-overlap': true,
        'icon-ignore-placement': true,
        ...label(11, [0, 0.4]),
      },
      'paint': halo,
    },
    // Penanda saya: kerucut arah hadap (rata di tanah) + pendaki beranimasi (paling atas).
    {
      'id': 'saya-arah',
      'type': 'symbol',
      'source': 'saya',
      'filter': [
        'all',
        titikType,
        [
          '==',
          ['get', 'adaArah'],
          true,
        ],
      ],
      'layout': {
        'icon-image': idArahSaya,
        'icon-rotate': ['get', 'arah'],
        'icon-rotation-alignment': 'map',
        'icon-pitch-alignment': 'map',
        'icon-allow-overlap': true,
        'icon-ignore-placement': true,
      },
    },
    {
      'id': 'saya-pendaki',
      'type': 'symbol',
      'source': 'saya',
      'filter': titikType,
      'layout': {
        'icon-image': ['get', 'ikon'],
        'icon-allow-overlap': true,
        'icon-ignore-placement': true,
      },
    },
  ];
}

/// Sumber data GeoJSON yang dipakai [lapisanPetaJalur].
const sumberPetaJalur = ['jalur', 'jejak', 'pos', 'waypoint', 'tujuan', 'saya'];
