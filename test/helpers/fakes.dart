import 'dart:io';
import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ropreny_maps/core/geo/geo.dart';
import 'package:ropreny_maps/core/sensors/baterai_service.dart';
import 'package:ropreny_maps/core/sensors/sensor_services.dart';
import 'package:ropreny_maps/data/db/database.dart';
import 'package:ropreny_maps/features/darurat/sinyal_sos.dart';
import 'package:ropreny_maps/data/models/gunung.dart';
import 'package:ropreny_maps/features/peta/map/peta_offline_service.dart';
import 'package:ropreny_maps/features/peta/map/peta_jalur_map.dart';
import 'package:ropreny_maps/features/peta/widgets/peta_skematik.dart';

/// Posisi palsu: di Jalur A antara Pos 2 dan Pos 3 Bawakaraeng.
const posisiUji = LatLon(-5.2820, 119.9276);

/// Jam acuan data cuaca tiruan; golden screenshot memakai jam tetap.
DateTime Function() jamUji = DateTime.now;

class FakeLokasiService implements LokasiService {
  FakeLokasiService({this.izin = StatusIzinLokasi.diizinkan});

  StatusIzinLokasi izin;
  final _ctrl = StreamController<PosisiGps>.broadcast();

  PosisiGps get _awal => PosisiGps(titik: posisiUji, akurasi: 4, waktu: DateTime.now(), elevasi: 2150, kecepatan: 0.8);

  /// Kirim posisi baru ke aliran (untuk menguji rekaman & peringatan).
  void kirim(PosisiGps p) => _ctrl.add(p);

  /// true bila GPS sedang didengarkan (aliran aktif).
  bool get gpsAktif => _ctrl.hasListener;

  @override
  Future<StatusIzinLokasi> status() async => izin;

  @override
  Future<StatusIzinLokasi> mintaIzin() async => izin = StatusIzinLokasi.diizinkan;

  /// Setelan GPS terakhir yang diminta aplikasi (interval & jarak minimum).
  SetelanGps? setelanTerakhir;

  @override
  Stream<PosisiGps> aliran(SetelanGps setelan) {
    setelanTerakhir = setelan;
    return _ctrl.stream;
  }

  @override
  Future<PosisiGps?> terakhir() async => izin == StatusIzinLokasi.diizinkan ? _awal : null;

  @override
  Future<void> bukaPengaturan() async {}
}

class FakeBateraiService implements BateraiService {
  FakeBateraiService({this.level = 80});

  int level;

  @override
  Stream<BacaanBaterai> aliran() => Stream.value((level: level, mengisi: false));
}

class FakeAlatSinyal implements AlatSinyal {
  bool senterNyala = false;
  bool peluitBunyi = false;

  @override
  Future<bool> adaSenter() async => true;

  @override
  Future<void> senter(bool nyala) async => senterNyala = nyala;

  @override
  Future<void> peluit(bool bunyi) async => peluitBunyi = bunyi;
}

class FakeKompasService implements KompasService {
  @override
  Stream<double?> arah() => Stream.value(312);
}

class FakeBarometerService implements BarometerService {
  @override
  Stream<double?> tekanan() => Stream.value(790);
}

class FakeOfflineService implements PetaOfflineService {
  FakeOfflineService([Iterable<String> paketAwal = const []])
      : _tersimpan = {for (final id in paketAwal) id: 7 << 20};

  final Map<String, int> _tersimpan;

  @override
  bool get didukung => true;

  @override
  Future<Map<String, int>> daftar() async => Map.of(_tersimpan);

  @override
  Future<void> hapus(String gunungId) async => _tersimpan.remove(gunungId);

  @override
  Future<void> batal(String gunungId) async => _tersimpan.remove(gunungId);

  @override
  Future<void> bersihkanCache() async {}

  @override
  Stream<ProgresUnduh> unduh(Gunung g) async* {
    yield const ProgresUnduh(0.5, 2 << 20);
    _tersimpan[g.id] = 7 << 20;
    yield const ProgresUnduh(1, 7 << 20);
  }
}

AppDatabase databaseUji() => AppDatabase(NativeDatabase.memory());

/// Jawaban Open-Meteo tiruan untuk 3 lokasi.
http.Client httpUji() => MockClient((req) async {
  if (req.url.host == 'nominatim.openstreetmap.org') {
    return http.Response(
      jsonEncode([
        {
          'osm_type': 'node',
          'osm_id': 123,
          'category': 'natural',
          'type': 'volcano',
          'name': 'Tangkuban Parahu',
          'lat': '-6.7596',
          'lon': '107.6098',
          'address': {'state': 'Jawa Barat', 'county': 'Bandung Barat'},
          'extratags': {'ele': '2084'},
        },
        {
          'osm_type': 'way',
          'osm_id': 9,
          'category': 'highway',
          'type': 'residential',
          'name': 'Jalan Tangkuban Parahu',
          'lat': '-7.0',
          'lon': '110.0',
          'address': {'state': 'Jawa Tengah'},
        },
      ]),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
  if (req.url.host.contains('overpass')) {
    // Data OSM asli sekitar Latimojong; gunung lain: tidak ada jalan setapak.
    final latimojong = req.body.contains('-3.3836');
    return http.Response.bytes(
      latimojong
          ? File('test/fixtures/overpass_latimojong.json').readAsBytesSync()
          : utf8.encode(jsonEncode({'elements': <Object>[]})),
      200,
    );
  }
  if (req.url.path == '/v1/elevation') {
    // Satu titik: 3100 m. Banyak titik: naik 20 m per titik (jalur yang digambar).
    final n = (req.url.queryParameters['latitude'] ?? '').split(',').length;
    return http.Response(
      jsonEncode({
        'elevation': n == 1 ? [3100.0] : [for (var i = 0; i < n; i++) 2200.0 + i * 20],
      }),
      200,
    );
  }
  final jam = [for (var i = 0; i < 48; i++) jamUji().add(Duration(hours: i)).toIso8601String().substring(0, 16)];
  Map<String, dynamic> lokasi(double suhu) => {
    'current': {
      'temperature_2m': suhu,
      'apparent_temperature': suhu - 3,
      'relative_humidity_2m': 88,
      'wind_speed_10m': 18,
      'wind_direction_10m': 225,
      'weather_code': 45,
      'uv_index': 2,
    },
    'hourly': {
      'time': jam,
      'temperature_2m': [for (var i = 0; i < 48; i++) suhu - (i % 24) / 4],
      'precipitation_probability': [for (var i = 0; i < 48; i++) i % 6 * 10],
      'weather_code': [for (var i = 0; i < 48; i++) i.isEven ? 3 : 61],
      'wind_speed_10m': [for (var i = 0; i < 48; i++) 15 + i % 20],
    },
  };
  return http.Response(jsonEncode([lokasi(11), lokasi(14), lokasi(21)]), 200);
});

/// Peta tiruan: platform view peta tidak tersedia di widget test.
Widget petaUji(String gunungId, PetaKontroler kontroler) => const PetaSkematik();
