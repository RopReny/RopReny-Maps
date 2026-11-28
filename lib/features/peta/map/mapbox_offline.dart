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

/// Unduhan yang sedang berjalan (id region → penutup aliran) & yang sudah dibatalkan pengguna.
final _berjalan = <String, void Function()>{};
final _dibatalkan = <String>{};

/// Unduh gaya peta [gaya] + tile area gunung ke region [idRegion]; progres 0–1 & byte terunduh.
/// Bisa dihentikan dengan [batalkanUnduhMapbox]: aliran berakhir dengan [UnduhanDibatalkan].
Stream<ProgresUnduh> unduhPaketMapbox({
  required String idRegion,
  required Gunung gunung,
  required String gaya,
  required int zoomMin,
  required int zoomMaks,
  List<String> tilesetTambahan = const [],
}) {
  final ctrl = StreamController<ProgresUnduh>();
  _dibatalkan.remove(idRegion);
  _berjalan[idRegion] = () {
    if (!ctrl.isClosed) {
      ctrl.addError(const UnduhanDibatalkan());
      unawaited(ctrl.close());
    }
  };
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
          acceptExpired: false,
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
    } finally {
      _berjalan.remove(idRegion);
      // SDK bisa tetap menyelesaikan unduhan di latar setelah dibatalkan: buang lagi hasilnya.
      if (_dibatalkan.remove(idRegion)) {
        try {
          await hapusPaketMapbox(idRegion);
        } catch (_) {}
      }
    }
  }

  unawaited(jalankan());
  return ctrl.stream;
}

/// Unduhan dihentikan oleh pengguna.
class UnduhanDibatalkan implements Exception {
  const UnduhanDibatalkan();

  @override
  String toString() => 'Unduhan dibatalkan.';
}

/// Hentikan unduhan region [idRegion]: aliran progres langsung berakhir, data setengah jadi dihapus,
/// dan bila SDK tetap menyelesaikannya di latar, hasilnya dihapus begitu selesai.
Future<void> batalkanUnduhMapbox(String idRegion) async {
  final tutup = _berjalan[idRegion];
  if (tutup == null) return;
  _dibatalkan.add(idRegion);
  tutup();
  try {
    await hapusPaketMapbox(idRegion);
  } catch (_) {}
}

/// Region tersimpan lengkap dengan awalan [awalan] → gunungId: ukuran (byte).
Future<Map<String, int>> daftarPaketMapbox(String awalan) async {
  if (!mapboxOfflineDidukung) return {};
  final store = await mb.TileStore.createDefault();
  final regions = await store.allTileRegions();
  return {
    for (final r in regions)
      if (r.id.startsWith(awalan) && r.requiredResourceCount > 0 && r.completedResourceCount >= r.requiredResourceCount)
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

  @override
  Future<void> batal(String gunungId) => batalkanUnduhMapbox('$_awalan$gunungId');

  /// Cache sementara dari penjelajahan online (paket tersimpan tidak ikut terhapus).
  @override
  Future<void> bersihkanCache() async {
    if (didukung) await mb.MapboxMapsOptions.clearData();
  }
}
