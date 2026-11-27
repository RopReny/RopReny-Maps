import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

import '../../../core/geo/geo.dart';
import '../../../data/jalur_pengguna.dart';
import '../../../data/models/gunung.dart';
import '../../../data/models/jalur.dart';
import '../../peta/map/mesin_peta.dart';
import '../../peta/map/peta_offline_service.dart';
import '../../peta/widgets/peta_skematik.dart';

/// Data yang digambar + aksi ketuk/tekan-lama dari peta.
class ArgGambarPeta {
  const ArgGambarPeta({
    required this.gunung,
    required this.garis,
    required this.pos,
    required this.onKetuk,
    required this.onTahan,
    this.tampilkanSimpul = true,
  });

  /// false untuk garis yang sudah jadi (ratusan titik): hanya garisnya yang digambar.
  final bool tampilkanSimpul;

  final Gunung gunung;
  final List<LatLon> garis;
  final List<PosBaru> pos;
  final ValueChanged<LatLon> onKetuk;
  final ValueChanged<LatLon> onTahan;
}

/// Pembangun peta gambar; di-override di test (platform view tidak tersedia di test).
final gambarPetaBuilderProvider = Provider<Widget Function(ArgGambarPeta)>(
  (ref) =>
      (a) => kIsWeb || !mapboxTersedia ? const PetaSkematik() : GambarJalurMap(arg: a),
);

String warnaPos(JenisPos j) => switch (j) {
  JenisPos.basecamp => '#2E7D32',
  JenisPos.sumberAir => '#1E88E5',
  JenisPos.puncak => '#C62828',
  JenisPos.persimpangan => '#F57C00',
  JenisPos.camp => '#8D6E63',
  JenisPos.shelter => '#5D6D7E',
  JenisPos.sinyal => '#00897B',
  JenisPos.bahaya => '#D32F2F',
  JenisPos.pemandangan => '#7B4FB8',
  _ => '#1E3A5F',
};

/// Peta Mapbox (topografi Outdoors, sama dengan peta Standar & paket offline-nya) untuk menggambar
/// jalur: ketuk = titik garis, tekan lama = pos.
class GambarJalurMap extends StatefulWidget {
  const GambarJalurMap({super.key, required this.arg});

  final ArgGambarPeta arg;

  @override
  State<GambarJalurMap> createState() => _GambarJalurMapState();
}

class _GambarJalurMapState extends State<GambarJalurMap> {
  mb.MapboxMap? _m;
  bool _siap = false;

  Map<String, dynamic> _fc(List<Map<String, dynamic>> f) => {'type': 'FeatureCollection', 'features': f};

  static LatLon _titik(mb.MapContentGestureContext c) =>
      LatLon(c.point.coordinates.lat.toDouble(), c.point.coordinates.lng.toDouble());

  Future<void> _petaDibuat(mb.MapboxMap m) async {
    _m = m;
    await m.scaleBar.updateSettings(mb.ScaleBarSettings(enabled: false));
    // Ketuk & tekan lama di peta (callback membaca widget terbaru, bukan yang saat peta dibuat).
    m.addInteraction(mb.TapInteraction.onMap((c) => widget.arg.onKetuk(_titik(c))), interactionID: 'gambar-ketuk');
    m.addInteraction(
      mb.LongTapInteraction.onMap((c) => widget.arg.onTahan(_titik(c))),
      interactionID: 'gambar-tahan',
    );
    final p = widget.arg.gunung.pusat;
    const r = radiusPaketDerajat + 0.1;
    await m.setBounds(
      mb.CameraBoundsOptions(
        bounds: mb.CoordinateBounds(
          southwest: mb.Point(coordinates: mb.Position(p.lon - r, p.lat - r)),
          northeast: mb.Point(coordinates: mb.Position(p.lon + r, p.lat + r)),
          infiniteBounds: false,
        ),
        minZoom: zoomMinPaket,
        maxZoom: 18,
        maxPitch: 0,
      ),
    );
  }

  Future<void> _gayaDimuat() async {
    final m = _m;
    if (m == null) return;
    await m.addStyleSource('gambar', jsonEncode({'type': 'geojson', 'data': _fc([])}));
    final garis = ['==', ['geometry-type'], 'LineString'];
    for (final l in [
      {
        'id': 'gambar-tepi',
        'type': 'line',
        'source': 'gambar',
        'filter': garis,
        'layout': {'line-cap': 'round', 'line-join': 'round'},
        'paint': {'line-color': '#FFFFFF', 'line-width': 8},
      },
      {
        'id': 'gambar-garis',
        'type': 'line',
        'source': 'gambar',
        'filter': garis,
        'layout': {'line-cap': 'round', 'line-join': 'round'},
        'paint': {'line-color': '#F57C00', 'line-width': 4.5},
      },
      {
        'id': 'gambar-simpul',
        'type': 'circle',
        'source': 'gambar',
        'filter': ['==', ['get', 'jenis'], 'simpul'],
        'paint': {'circle-radius': 4, 'circle-color': '#FFFFFF', 'circle-stroke-color': '#F57C00', 'circle-stroke-width': 2},
      },
      {
        'id': 'gambar-pos',
        'type': 'circle',
        'source': 'gambar',
        'filter': ['==', ['get', 'jenis'], 'pos'],
        'paint': {
          'circle-radius': 9,
          'circle-color': ['get', 'warna'],
          'circle-stroke-color': '#FFFFFF',
          'circle-stroke-width': 3,
        },
      },
      {
        'id': 'gambar-label',
        'type': 'symbol',
        'source': 'gambar',
        'filter': ['==', ['get', 'jenis'], 'pos'],
        'layout': {
          'text-field': ['get', 'nama'],
          'text-font': ['DIN Pro Medium', 'Arial Unicode MS Regular'],
          'text-size': 12,
          'text-offset': [0, 1.4],
          'text-anchor': 'top',
        },
        'paint': {'text-color': '#1E3A5F', 'text-halo-color': '#FFFFFF', 'text-halo-width': 1.5},
      },
    ]) {
      await m.addStyleLayer(jsonEncode(l), null);
    }
    _siap = true;
    await _perbarui();
  }

  Future<void> _perbarui() async {
    final m = _m;
    if (m == null || !_siap) return;
    final a = widget.arg;
    await m.setStyleSourceProperty(
      'gambar',
      'data',
      jsonEncode(
        _fc([
          if (a.garis.length >= 2)
            {
              'type': 'Feature',
              'properties': <String, dynamic>{},
              'geometry': {
                'type': 'LineString',
                'coordinates': [
                  for (final p in a.garis) [p.lon, p.lat],
                ],
              },
            },
          if (a.tampilkanSimpul)
            for (final p in a.garis)
              {
                'type': 'Feature',
                'properties': {'jenis': 'simpul'},
                'geometry': {
                  'type': 'Point',
                  'coordinates': [p.lon, p.lat],
                },
              },
          for (final p in a.pos)
            {
              'type': 'Feature',
              'properties': {'jenis': 'pos', 'warna': warnaPos(p.jenis), 'nama': p.nama},
              'geometry': {
                'type': 'Point',
                'coordinates': [p.titik.lon, p.titik.lat],
              },
            },
        ]),
      ),
    );
  }

  @override
  void didUpdateWidget(GambarJalurMap lama) {
    super.didUpdateWidget(lama);
    unawaited(_perbarui());
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.arg.gunung.pusat;
    return mb.MapWidget(
      styleUri: gayaStandarMapbox,
      viewport: mb.CameraViewportState(center: mb.Point(coordinates: mb.Position(p.lon, p.lat)), zoom: 13),
      onMapCreated: (m) => unawaited(_petaDibuat(m)),
      onStyleLoadedListener: (_) => unawaited(_gayaDimuat()),
      gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)},
    );
  }
}
