import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../../../core/geo/geo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/sensors/sensor_services.dart';
import '../../../data/db/database.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/rekaman_notifier.dart';
import '../../navigasi/sensor_providers.dart';
import '../../navigasi/tujuan_provider.dart';
import '../peta_state.dart';
import '../widgets/peta_skematik.dart';
import 'penanda_peta.dart';
import 'peta_offline_service.dart';

/// Perintah kamera dari tombol kontrol di luar peta.
class PetaKontroler {
  ml.MapLibreMapController? _c;
  LatLon? Function()? _posisi;

  Future<void> zoom(double delta) async => _c?.animateCamera(ml.CameraUpdate.zoomBy(delta));

  Future<void> pusatkan() async {
    final p = _posisi?.call();
    if (p != null) await _c?.animateCamera(ml.CameraUpdate.newLatLngZoom(ml.LatLng(p.lat, p.lon), 15));
  }

  Future<void> ke(LatLon p, {double zoom = 14}) async =>
      _c?.animateCamera(ml.CameraUpdate.newLatLngZoom(ml.LatLng(p.lat, p.lon), zoom));
}

/// Pembangun widget peta; di-override di test dengan peta tiruan (platform view tidak tersedia di test).
final petaBuilderProvider = Provider<Widget Function(String gunungId, PetaKontroler kontroler)>(
  (ref) =>
      (gunungId, kontroler) =>
          // Web: MapLibre butuh skrip JS tambahan; pakai pratinjau sampai target web diaktifkan.
          kIsWeb ? const PetaSkematik() : PetaJalurMap(gunungId: gunungId, kontroler: kontroler),
);

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Peta MapLibre (tile vektor OpenFreeMap, tersedia offline setelah paket diunduh)
/// dengan lapisan jalur A/B/C, pos, jejak rekaman, dan waypoint pribadi.
class PetaJalurMap extends ConsumerStatefulWidget {
  const PetaJalurMap({super.key, required this.gunungId, required this.kontroler});

  final String gunungId;
  final PetaKontroler kontroler;

  @override
  ConsumerState<PetaJalurMap> createState() => _PetaJalurMapState();
}

class _PetaJalurMapState extends ConsumerState<PetaJalurMap> {
  ml.MapLibreMapController? _c;
  bool _gayaSiap = false;

  @override
  void initState() {
    super.initState();
    widget.kontroler._posisi = () => ref.read(posisiProvider).value?.titik;
  }

  Future<void> _gayaDimuat() async {
    final c = _c;
    if (c == null) return;
    await c.addGeoJsonSource('jalur', _fc([]));
    await c.addGeoJsonSource('jejak', _fc([]));
    await c.addGeoJsonSource('pos', _fc([]));
    await c.addGeoJsonSource('waypoint', _fc([]));
    await c.addGeoJsonSource('tujuan', _fc([]));

    // Jalur alternatif: putus-putus, transparan.
    await c.addLineLayer(
      'jalur',
      'jalur-alt',
      const ml.LineLayerProperties(
        lineColor: [ml.Expressions.get, 'warna'],
        lineWidth: 3.5,
        lineOpacity: 0.7,
        lineDasharray: [2, 1.5],
        lineCap: 'round',
      ),
      filter: ['==', 'aktif', false],
    );
    // Jalur aktif: garis tegas dengan tepi putih.
    await c.addLineLayer(
      'jalur',
      'jalur-aktif-tepi',
      const ml.LineLayerProperties(lineColor: '#FFFFFF', lineWidth: 8, lineCap: 'round', lineJoin: 'round'),
      filter: ['==', 'aktif', true],
    );
    await c.addLineLayer(
      'jalur',
      'jalur-aktif',
      const ml.LineLayerProperties(
        lineColor: [ml.Expressions.get, 'warna'],
        lineWidth: 5,
        lineCap: 'round',
        lineJoin: 'round',
      ),
      filter: ['==', 'aktif', true],
    );
    // Jejak yang direkam: oranye.
    await c.addLineLayer(
      'jejak',
      'jejak',
      const ml.LineLayerProperties(lineColor: '#F57C00', lineWidth: 4.5, lineCap: 'round', lineJoin: 'round'),
    );
    // Garis arah ke tujuan bebas (titik / kembali lewat jejak): oranye putus-putus.
    await c.addLineLayer(
      'tujuan',
      'tujuan-garis',
      const ml.LineLayerProperties(lineColor: '#F57C00', lineWidth: 3, lineDasharray: [1.5, 1.5], lineCap: 'round'),
      filter: ['==', '\$type', 'LineString'],
    );
    await c.addCircleLayer(
      'tujuan',
      'tujuan-titik',
      const ml.CircleLayerProperties(
        circleRadius: 9,
        circleColor: '#F57C00',
        circleStrokeColor: '#FFFFFF',
        circleStrokeWidth: 3,
      ),
      filter: ['==', '\$type', 'Point'],
    );

    // Ikon penanda: basecamp, pos, mata air, simpang, puncak, titik pribadi.
    final rasio = mounted ? MediaQuery.devicePixelRatioOf(context) : 3.0;
    for (final g in semuaGayaPenanda()) {
      await c.addImage(g.id, await pngPenanda(g, rasio: rasio));
    }
    await c.addSymbolLayer(
      'pos',
      'pos-ikon',
      const ml.SymbolLayerProperties(
        iconImage: [ml.Expressions.get, 'ikon'],
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
        textField: [ml.Expressions.get, 'nama'],
        textFont: ['Noto Sans Regular'],
        textSize: 12,
        textOffset: [0, 1.4],
        textAnchor: 'top',
        textColor: '#191C1E',
        textHaloColor: '#FFFFFF',
        textHaloWidth: 1.5,
        textOptional: true,
      ),
    );
    await c.addSymbolLayer(
      'waypoint',
      'waypoint',
      const ml.SymbolLayerProperties(
        iconImage: [ml.Expressions.get, 'ikon'],
        iconAnchor: 'bottom',
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
        textField: [ml.Expressions.get, 'nama'],
        textFont: ['Noto Sans Regular'],
        textSize: 11,
        textOffset: [0, 0.4],
        textAnchor: 'top',
        textColor: '#191C1E',
        textHaloColor: '#FFFFFF',
        textHaloWidth: 1.5,
        textOptional: true,
      ),
    );
    _gayaSiap = true;
    await _perbaruiSemua();
  }

  Map<String, dynamic> _fc(List<Map<String, dynamic>> fitur) => {'type': 'FeatureCollection', 'features': fitur};

  List<List<double>> _koord(List<LatLon> g) => [
    for (final p in g) [p.lon, p.lat],
  ];

  Future<void> _perbaruiTujuan(NavTujuan? n) async {
    final c = _c;
    if (c == null || !_gayaSiap) return;
    await c.setGeoJsonSource(
      'tujuan',
      _fc([
        if (n != null)
          {
            'type': 'Feature',
            'properties': <String, dynamic>{},
            'geometry': {
              'type': 'LineString',
              // Mengikuti kelokan jalur/jejak sampai tujuan (garis lurus hanya untuk tujuan titik).
              'coordinates': _koord(n.garisPandu),
            },
          },
        if (n != null)
          {
            'type': 'Feature',
            'properties': <String, dynamic>{},
            'geometry': {
              'type': 'Point',
              'coordinates': [n.akhir.lon, n.akhir.lat],
            },
          },
      ]),
    );
  }

  Future<void> _perbaruiSemua() async {
    await _perbaruiTujuan(ref.read(navTujuanProvider));
    await _perbaruiJalur();
    await _perbaruiJejak(ref.read(rekamanProvider).jejak);
    await _perbaruiWaypoint(ref.read(waypointDbProvider).value ?? const []);
  }

  Future<void> _perbaruiJalur() async {
    final c = _c;
    if (c == null || !_gayaSiap) return;
    final aktif = ref.read(jalurAktifProvider);
    final lapisan = ref.read(lapisanPetaProvider);
    final semua = [
      for (final j in ref.read(jalurGunungProvider(widget.gunungId))) ref.read(jalurLengkapProvider(j.id)) ?? j,
    ];
    final garis = <Map<String, dynamic>>[];
    final pos = <String, Map<String, dynamic>>{};
    for (final j in semua) {
      final isAktif = aktif?.jalur.id == j.id;
      if (!isAktif && !lapisan.jalurAlternatif) continue;
      if (j.geometri.length > 1) {
        garis.add({
          'type': 'Feature',
          'properties': {'aktif': isAktif, 'warna': _hex(AppColors.trail(j.kode)), 'kode': j.kode},
          'geometry': {'type': 'LineString', 'coordinates': _koord(j.geometri)},
        });
      }
      for (final p in j.pos) {
        if (p.lokasi == null) continue;
        if (!lapisan.mataAir && p.jenis == JenisPos.sumberAir) continue;
        pos.putIfAbsent(p.nama, () {
          return {
            'type': 'Feature',
            'properties': {'nama': p.nama, 'ikon': gayaPos(p.jenis, j.kode).id},
            'geometry': {
              'type': 'Point',
              'coordinates': [p.lokasi!.lon, p.lokasi!.lat],
            },
          };
        });
      }
    }
    await c.setGeoJsonSource('jalur', _fc(garis));
    await c.setGeoJsonSource('pos', _fc(pos.values.toList()));
  }

  Future<void> _perbaruiJejak(List<LatLon> jejak) async {
    final c = _c;
    if (c == null || !_gayaSiap) return;
    await c.setGeoJsonSource(
      'jejak',
      _fc([
        if (jejak.length > 1)
          {
            'type': 'Feature',
            'properties': <String, dynamic>{},
            'geometry': {'type': 'LineString', 'coordinates': _koord(jejak)},
          },
      ]),
    );
  }

  Future<void> _perbaruiWaypoint(List<Waypoint> daftar) async {
    final c = _c;
    if (c == null || !_gayaSiap) return;
    await c.setGeoJsonSource(
      'waypoint',
      _fc([
        for (final w in daftar)
          {
            'type': 'Feature',
            'properties': {'nama': w.nama, 'ikon': gayaWaypoint(w.kategori).id},
            'geometry': {
              'type': 'Point',
              'coordinates': [w.lon, w.lat],
            },
          },
      ]),
    );
  }

  /// Batas geser kamera: area paket peta gunung + margin, diperluas agar posisi pendaki
  /// (mis. masih di kota) tetap bisa dilihat.
  ml.LatLngBounds _batasGeser(LatLon pusat, (double, double)? posisi) {
    const m = radiusPaketDerajat + 0.1; // ≈ 18 km dari puncak
    var s = pusat.lat - m, n = pusat.lat + m, w = pusat.lon - m, e = pusat.lon + m;
    if (posisi != null) {
      final (lat, lon) = posisi;
      s = math.min(s, lat - 0.05);
      n = math.max(n, lat + 0.05);
      w = math.min(w, lon - 0.05);
      e = math.max(e, lon + 0.05);
    }
    return ml.LatLngBounds(southwest: ml.LatLng(s, w), northeast: ml.LatLng(n, e));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(jalurAktifProvider, (_, _) => _perbaruiJalur());
    ref.listen(lapisanPetaProvider, (_, _) => _perbaruiJalur());
    ref.listen(jalurImporProvider, (_, _) => _perbaruiJalur());
    ref.listen(rekamanProvider.select((r) => r.jejak), (_, j) => _perbaruiJejak(j));
    ref.listen(waypointDbProvider, (_, w) => _perbaruiWaypoint(w.value ?? const []));
    ref.listen(navTujuanProvider, (_, n) => _perbaruiTujuan(n));
    ref.listen(ikutiArahProvider, (_, ikuti) {
      _c?.updateMyLocationTrackingMode(
        ikuti ? ml.MyLocationTrackingMode.trackingCompass : ml.MyLocationTrackingMode.tracking,
      );
    });

    final izin = ref.watch(izinLokasiProvider).value == StatusIzinLokasi.diizinkan;
    final gunung = ref.watch(gunungProvider(widget.gunungId));
    final pusat = ref.read(posisiProvider).value?.titik ?? gunung?.pusat ?? const LatLon(-5.3173, 119.944);
    // Posisi dibulatkan ±5 km agar batas geser tidak dihitung ulang setiap fix GPS.
    final posisiKasar = ref.watch(
      posisiProvider.select((p) {
        final t = p.value?.titik;
        return t == null ? null : ((t.lat * 20).round() / 20, (t.lon * 20).round() / 20);
      }),
    );
    final batas = _batasGeser(gunung?.pusat ?? pusat, posisiKasar);

    return ml.MapLibreMap(
      styleString: gayaPetaUrl,
      initialCameraPosition: ml.CameraPosition(target: ml.LatLng(pusat.lat, pusat.lon), zoom: 13),
      // Batas zoom: di bawah zoomMinPaket tile tidak ikut diunduh (peta kosong saat offline),
      // dan zoom out terlalu jauh membuat peta dunia tampil terpotong. Di atas 17 hanya overzoom buram.
      minMaxZoomPreference: const ml.MinMaxZoomPreference(zoomMinPaket, zoomMaksTampil),
      cameraTargetBounds: ml.CameraTargetBounds(batas),
      onMapCreated: (c) {
        _c = c;
        widget.kontroler._c = c;
      },
      onStyleLoadedCallback: () => unawaited(_gayaDimuat()),
      myLocationEnabled: izin,
      myLocationTrackingMode: izin ? ml.MyLocationTrackingMode.tracking : ml.MyLocationTrackingMode.none,
      myLocationRenderMode: ml.MyLocationRenderMode.compass,
      compassEnabled: false,
      rotateGesturesEnabled: true,
      attributionButtonPosition: ml.AttributionButtonPosition.bottomRight,
      gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)},
    );
  }
}
