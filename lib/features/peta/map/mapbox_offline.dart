import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

import '../../../core/geo/geo.dart';
import '../../../data/models/gunung.dart';
import 'mesin_peta.dart';
import 'peta_offline_service.dart';

/// Unduhan & penyimpanan offline Mapbox (TileStore), dipakai paket Standar maupun Satelit/3D.
bool get mapboxOfflineDidukung =>
    mapboxTersedia &&
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

/// Kotak area paket di sekitar pusat gunung (GeoJSON Polygon).
Map<String, Object?> areaPaket(LatLon pusat) {
  const r = radiusPaketDerajat;
  final s = pusat.lat - r, n = pusat.lat + r, w = pusat.lon - r, e = pusat.lon + r;
  return {
    'type': 'Polygon',
    'coordinates': [
      [
        [w, s],
        [e, s],
        [e, n],
        [w, n],
        [w, s],
      ],
    ],
  };
}

/// Unduh gaya peta [gaya] + tile area gunung ke region [idRegion]; progres 0–1 & byte terunduh.
Stream<ProgresUnduh> unduhPaketMapbox({
  required String idRegion,
  required Gunung gunung,
  required String gaya,
  required int zoomMin,
  required int zoomMaks,
  List<String> tilesetTambahan = const [],
}) {
  final ctrl = StreamController<ProgresUnduh>();
  Future<void> jalankan() async {
    try {
      // 1. Gaya peta (aturan tampilan, ikon, font) — kecil, dipakai bersama semua gunung.
      final offline = await mb.OfflineManager.create();
      await offline.loadStylePack(
        gaya,
        mb.StylePackLoadOptions(
          glyphsRasterizationMode: mb.GlyphsRasterizationMode.IDEOGRAPHS_RASTERIZED_LOCALLY,
          acceptExpired: false,
        ),
        (p) {
          if (!ctrl.isClosed && p.requiredResourceCount > 0) {
            ctrl.add(ProgresUnduh(0.05 * p.completedResourceCount / p.requiredResourceCount, 0));
          }
        },
      );
      // 2. Tile area gunung.
      final store = await mb.TileStore.createDefault();
      final hasil = await store.loadTileRegion(
        idRegion,
        mb.TileRegionLoadOptions(
          geometry: areaPaket(gunung.pusat),
          descriptorsOptions: [
            mb.TilesetDescriptorOptions(
              styleURI: gaya,
              minZoom: zoomMin,
              maxZoom: zoomMaks,
              tilesets: tilesetTambahan.isEmpty ? null : tilesetTambahan,
            ),
          ],
          metadata: {'gunungId': gunung.id, 'nama': gunung.nama},
          acceptExpired: true,
          networkRestriction: mb.NetworkRestriction.NONE,
        ),
        (p) {
          if (ctrl.isClosed || p.requiredResourceCount == 0) return;
          final t = p.completedResourceCount / math.max(1, p.requiredResourceCount);
          ctrl.add(ProgresUnduh((0.05 + 0.95 * t).clamp(0, 1), p.completedResourceSize));
        },
      );
      if (!ctrl.isClosed) {
        ctrl.add(ProgresUnduh(1, hasil.completedResourceSize));
        await ctrl.close();
      }
    } catch (e) {
      if (!ctrl.isClosed) {
        ctrl.addError(e);
        await ctrl.close();
      }
    }
  }

  unawaited(jalankan());
  return ctrl.stream;
}

/// Region tersimpan lengkap dengan awalan [awalan] → gunungId: ukuran (byte).
Future<Map<String, int>> daftarPaketMapbox(String awalan) async {
  if (!mapboxOfflineDidukung) return {};
  final store = await mb.TileStore.createDefault();
  final regions = await store.allTileRegions();
  return {
    for (final r in regions)
      if (r.id.startsWith(awalan) && r.completedResourceCount >= r.requiredResourceCount)
        r.id.substring(awalan.length): r.completedResourceSize,
  };
}

Future<void> hapusPaketMapbox(String idRegion) async {
  if (!mapboxOfflineDidukung) return;
  final store = await mb.TileStore.createDefault();
  await store.removeRegion(idRegion);
}

/// Paket peta Standar (topografi Mapbox Outdoors) per gunung.
class MapboxStandarOffline implements PetaOfflineService {
  const MapboxStandarOffline();

  static const _awalan = 'std-';

  @override
  bool get didukung => mapboxOfflineDidukung;

  @override
  Future<Map<String, int>> daftar() => daftarPaketMapbox(_awalan);

  @override
  Stream<ProgresUnduh> unduh(Gunung g) => unduhPaketMapbox(
    idRegion: '$_awalan${g.id}',
    gunung: g,
    gaya: gayaStandarMapbox,
    zoomMin: zoomMinPaket.toInt(),
    zoomMaks: zoomMaksPaket.toInt(),
  );

  @override
  Future<void> hapus(String gunungId) => hapusPaketMapbox('$_awalan$gunungId');

  /// Cache sementara dari penjelajahan online (paket tersimpan tidak ikut terhapus).
  @override
  Future<void> bersihkanCache() async {
    if (didukung) await mb.MapboxMapsOptions.clearData();
  }
}
