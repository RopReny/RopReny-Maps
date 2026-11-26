import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../../../data/models/gunung.dart';

/// Gaya peta vektor OpenFreeMap (OpenStreetMap, gratis, tanpa API key).
/// URL yang sama dipakai untuk unduhan offline agar tile tersedia tanpa sinyal.
const gayaPetaUrl = 'https://tiles.openfreemap.org/styles/liberty';

/// Radius area paket peta di sekitar pusat gunung (derajat, ≈ 13 km).
const radiusPaketDerajat = 0.065;

/// Tile vektor OpenFreeMap tersedia sampai zoom 14; di atasnya di-overzoom tanpa unduhan tambahan.
const zoomMinPaket = 9.0;
const zoomMaksPaket = 14.0;

/// Zoom maksimum di layar peta (tile zoom 14 di-overzoom sampai sini).
const zoomMaksTampil = 17.0;

class ProgresUnduh {
  const ProgresUnduh(this.progres, this.bytes);

  /// 0–1
  final double progres;
  final int bytes;
}

abstract interface class PetaOfflineService {
  bool get didukung;

  /// gunungId → id region MapLibre yang sudah tersimpan.
  Future<Map<String, int>> daftar();

  Stream<ProgresUnduh> unduh(Gunung g);

  Future<void> hapus(int regionId);

  /// Menghapus cache tile dari penjelajahan online (bukan paket offline).
  Future<void> bersihkanCache();
}

class MapLibreOfflineService implements PetaOfflineService {
  const MapLibreOfflineService();

  @override
  bool get didukung =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<Map<String, int>> daftar() async {
    if (!didukung) return {};
    final regions = await ml.getListOfRegions();
    return {
      for (final r in regions)
        if (r.metadata['gunungId'] is String) r.metadata['gunungId'] as String: r.id,
    };
  }

  @override
  Stream<ProgresUnduh> unduh(Gunung g) {
    final ctrl = StreamController<ProgresUnduh>();
    var bytes = 0;
    final r = radiusPaketDerajat;
    Future<void> jalankan() async {
      try {
        await ml.downloadOfflineRegion(
          ml.OfflineRegionDefinition(
            bounds: ml.LatLngBounds(
              southwest: ml.LatLng(g.pusat.lat - r, g.pusat.lon - r),
              northeast: ml.LatLng(g.pusat.lat + r, g.pusat.lon + r),
            ),
            mapStyleUrl: gayaPetaUrl,
            minZoom: zoomMinPaket,
            maxZoom: zoomMaksPaket,
          ),
          metadata: {'gunungId': g.id, 'nama': g.nama},
          onEvent: (e) {
            if (ctrl.isClosed) return;
            if (e is ml.InProgress) {
              bytes = e.completedResourceSize;
              // Plugin mengirim persen (0–100); jaga-jaga bila skala 0–1.
              final p = e.progress > 1 ? e.progress / 100 : e.progress;
              ctrl.add(ProgresUnduh(p.clamp(0, 1), bytes));
            } else if (e is ml.Success) {
              ctrl.add(ProgresUnduh(1, bytes));
              ctrl.close();
            } else if (e is ml.Error) {
              ctrl.addError(e.cause.message ?? 'Unduhan gagal');
              ctrl.close();
            }
          },
        );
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

  @override
  Future<void> hapus(int regionId) async {
    if (didukung) await ml.deleteOfflineRegion(regionId);
  }

  @override
  Future<void> bersihkanCache() async {
    if (didukung) await ml.clearAmbientCache();
  }
}
