import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

import '../../../data/providers.dart';
import '../../navigasi/sensor_providers.dart';
import 'mesin_peta.dart';
import 'peta_jalur_map.dart';

/// Peta satelit Mapbox, dengan semua lapisan jalur, jejak & penanda pendaki yang sama seperti
/// peta standar. [tigaDimensi]: gunung timbul (terrain) + langit + kamera miring; selain itu
/// citra satelit datar dilihat dari atas. Offline bila paket satelit gunung sudah diunduh.
class PetaMapbox extends ConsumerStatefulWidget {
  const PetaMapbox({
    super.key,
    required this.gunungId,
    required this.kontroler,
    this.gaya = gayaSatelitMapbox,
    this.tigaDimensi = true,
  });

  final String gunungId;
  final PetaKontroler kontroler;

  /// URI gaya Mapbox: [gayaStandarMapbox] (topografi) atau [gayaSatelitMapbox].
  final String gaya;
  final bool tigaDimensi;

  @override
  ConsumerState<PetaMapbox> createState() => _PetaMapboxState();
}

class _PetaMapboxState extends ConsumerState<PetaMapbox>
    with SingleTickerProviderStateMixin, PenggerakPeta<PetaMapbox> {
  MesinMapbox? _mb;

  @override
  String get gunungId => widget.gunungId;
  @override
  PetaKontroler get kontroler => widget.kontroler;

  /// Kemiringan kamera awal agar bentuk gunung langsung terlihat 3D.
  static const _miringAwal = 60.0;

  Future<void> _petaDibuat(mb.MapboxMap m) async {
    final mesin = MesinMapbox(m);
    _mb = mesin;
    pasangMesin(mesin);
    // Kompas & skala bawaan disembunyikan (aplikasi punya kompas sendiri); logo & atribusi Mapbox tetap tampil.
    await m.scaleBar.updateSettings(mb.ScaleBarSettings(enabled: false));
    await m.compass.updateSettings(mb.CompassSettings(enabled: false));
    final b = batasGeser();
    await m.setBounds(
      mb.CameraBoundsOptions(
        bounds: mb.CoordinateBounds(
          southwest: mb.Point(coordinates: mb.Position(b.w, b.s)),
          northeast: mb.Point(coordinates: mb.Position(b.e, b.n)),
          infiniteBounds: false,
        ),
        minZoom: 8,
        maxZoom: 18,
        // Satelit datar tetap dilihat dari atas; kemiringan hanya untuk mode 3D.
        maxPitch: widget.tigaDimensi ? 85 : 0,
      ),
    );
  }

  Future<void> _gayaSiap() async {
    final mesin = _mb;
    if (mesin == null) return;
    if (widget.tigaDimensi) {
      try {
        await mesin.aktifkan3D();
      } catch (e) {
        debugPrint('Terrain 3D gagal dimuat: $e');
      }
    }
    await gayaDimuat();
  }

  @override
  Widget build(BuildContext context) {
    dengarkanPerubahan();
    ref.watch(gunungProvider(widget.gunungId));
    ref.watch(posisiProvider.select((p) => p.hasValue));
    final pusat = pusatAwal;

    return pendeteksiGeser(
      mb.MapWidget(
        styleUri: widget.gaya,
        viewport: mb.CameraViewportState(
          center: mb.Point(coordinates: mb.Position(pusat.lon, pusat.lat)),
          zoom: 14.5,
          pitch: widget.tigaDimensi ? _miringAwal : 0,
        ),
        onMapCreated: (m) => unawaited(_petaDibuat(m)),
        onStyleLoadedListener: (_) => unawaited(_gayaSiap()),
        onCameraChangeListener: (e) => _mb?.kameraBerubah(e.cameraState),
        // Peta diputar manual: arah hadap pendaki relatif layar ikut diperbarui.
        onMapIdleListener: (_) => unawaited(kirimSaya()),
        gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)},
      ),
    );
  }
}
