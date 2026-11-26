import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:sensors_plus/sensors_plus.dart';

import '../geo/geo.dart';

/// Satu pembacaan GPS.
class PosisiGps {
  const PosisiGps({
    required this.titik,
    required this.akurasi,
    required this.waktu,
    this.elevasi,
    this.kecepatan = 0,
    this.arahGerak,
  });

  final LatLon titik;

  /// Radius akurasi horizontal (m).
  final double akurasi;
  final DateTime waktu;

  /// Ketinggian GPS (m di atas elipsoid, mendekati mdpl).
  final double? elevasi;

  /// Kecepatan (m/s).
  final double kecepatan;

  /// Arah gerak dari GPS (derajat), null bila diam.
  final double? arahGerak;
}

enum StatusIzinLokasi { diizinkan, ditolak, ditolakPermanen, layananMati }

/// Pengaturan aliran GPS.
class SetelanGps {
  const SetelanGps({this.intervalDetik = 5, this.jarakMinM = 3, this.latar = false});

  final int intervalDetik;
  final int jarakMinM;

  /// true = jalankan foreground service agar tetap merekam saat layar mati.
  final bool latar;

  @override
  bool operator ==(Object other) =>
      other is SetelanGps &&
      other.intervalDetik == intervalDetik &&
      other.jarakMinM == jarakMinM &&
      other.latar == latar;

  @override
  int get hashCode => Object.hash(intervalDetik, jarakMinM, latar);
}

abstract interface class LokasiService {
  Future<StatusIzinLokasi> status();
  Future<StatusIzinLokasi> mintaIzin();
  Stream<PosisiGps> aliran(SetelanGps setelan);
  Future<PosisiGps?> terakhir();
  Future<void> bukaPengaturan();
}

class GeolocatorLokasiService implements LokasiService {
  const GeolocatorLokasiService();

  Future<StatusIzinLokasi> _petakan(LocationPermission p) async {
    if (!await Geolocator.isLocationServiceEnabled()) return StatusIzinLokasi.layananMati;
    return switch (p) {
      LocationPermission.always || LocationPermission.whileInUse => StatusIzinLokasi.diizinkan,
      LocationPermission.deniedForever => StatusIzinLokasi.ditolakPermanen,
      _ => StatusIzinLokasi.ditolak,
    };
  }

  @override
  Future<StatusIzinLokasi> status() async => _petakan(await Geolocator.checkPermission());

  @override
  Future<StatusIzinLokasi> mintaIzin() async {
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    // Notifikasi diperlukan untuk foreground service rekam jejak (Android 13+).
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await ph.Permission.notification.request();
    }
    return _petakan(p);
  }

  @override
  Stream<PosisiGps> aliran(SetelanGps s) {
    final LocationSettings settings;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: s.jarakMinM,
        intervalDuration: Duration(seconds: s.intervalDetik),
        foregroundNotificationConfig: s.latar
            ? const ForegroundNotificationConfig(
                notificationTitle: 'RopReny Maps merekam jejak',
                notificationText: 'Posisi tetap direkam saat layar mati. Ketuk untuk membuka peta.',
                enableWakeLock: true,
                setOngoing: true,
              )
            : null,
      );
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      settings = AppleSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: s.jarakMinM,
        activityType: ActivityType.fitness,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: s.latar,
        showBackgroundLocationIndicator: s.latar,
      );
    } else {
      settings = LocationSettings(accuracy: LocationAccuracy.best, distanceFilter: s.jarakMinM);
    }
    return Geolocator.getPositionStream(locationSettings: settings).map(_konversi);
  }

  @override
  Future<PosisiGps?> terakhir() async {
    final p = await Geolocator.getLastKnownPosition();
    return p == null ? null : _konversi(p);
  }

  @override
  Future<void> bukaPengaturan() => Geolocator.openAppSettings();

  static PosisiGps _konversi(Position p) => PosisiGps(
    titik: LatLon(p.latitude, p.longitude),
    akurasi: p.accuracy,
    waktu: p.timestamp,
    elevasi: p.altitude == 0 ? null : p.altitude,
    kecepatan: p.speed < 0 ? 0 : p.speed,
    arahGerak: p.speed > 0.5 ? p.heading : null,
  );
}

/// Kompas dari magnetometer (arah hadap perangkat, derajat dari utara).
abstract interface class KompasService {
  Stream<double?> arah();
}

class FlutterCompassService implements KompasService {
  const FlutterCompassService();

  @override
  Stream<double?> arah() {
    final events = FlutterCompass.events;
    if (events == null) return Stream.value(null); // perangkat tanpa magnetometer
    return events.map((e) => e.heading == null ? null : (e.heading! + 360) % 360);
  }
}

/// Barometer (hPa). Banyak ponsel tidak punya sensor ini.
abstract interface class BarometerService {
  Stream<double?> tekanan();
}

class SensorsPlusBarometerService implements BarometerService {
  const SensorsPlusBarometerService();

  @override
  Stream<double?> tekanan() {
    if (kIsWeb) return Stream.value(null);
    return barometerEventStream(
      samplingPeriod: SensorInterval.normalInterval,
    ).map<double?>((e) => e.pressure).handleError((Object _) {}).transform(_kosongBilaGagal());
  }

  StreamTransformer<double?, double?> _kosongBilaGagal() => StreamTransformer.fromHandlers(
    handleError: (e, st, sink) {
      sink.add(null);
      sink.close();
    },
  );
}
