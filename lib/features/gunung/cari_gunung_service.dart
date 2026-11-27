import 'dart:math' as math;
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../core/geo/geo.dart';
import '../../data/katalog/katalog.dart';
import '../../data/models/gunung.dart';
import '../cuaca/cuaca_service.dart';

/// Hasil pencarian gunung dari OpenStreetMap.
class HasilCariGunung {
  const HasilCariGunung({
    required this.osmId,
    required this.nama,
    required this.provinsi,
    required this.wilayah,
    required this.pusat,
    this.ketinggian,
  });

  final String osmId;
  final String nama;
  final String provinsi;
  final String wilayah;
  final LatLon pusat;

  /// Tag `ele` OSM (mdpl), bila ada.
  final int? ketinggian;

  Gunung keGunung({required int ketinggian}) => Gunung(
    id: 'osm-$osmId',
    nama: nama,
    provinsi: provinsi,
    wilayah: wilayah,
    pulau: Katalog.pulauDariProvinsi(provinsi),
    ketinggian: ketinggian,
    ukuranPaketMb: 8,
    status: StatusPaket.tersedia,
    pusat: pusat,
  );
}

/// Mencari puncak/gunung di Indonesia lewat Nominatim (OpenStreetMap). Perlu internet.
/// Sesuai kebijakan Nominatim: dipanggil hanya saat pengguna menekan cari (bukan tiap ketikan),
/// dengan User-Agent yang menyebut nama aplikasi.
class CariGunungService {
  CariGunungService(this._client);

  final http.Client _client;

  static const _header = {'User-Agent': 'RopRenyMaps/1.0 (aplikasi navigasi pendakian)', 'Accept-Language': 'id'};

  /// Jenis objek OSM yang dianggap gunung.
  /// Nama yang sudah diawali kata bentang alam tidak perlu ditambah "Gunung".
  static final _awalanAlami = RegExp(
    r'^(gunung|gn\.?|bukit|bt\.|puncak|pasir|pegunungan|tanjung)',
    caseSensitive: false,
  );

  static const _jenisGunung = {'peak', 'volcano', 'mountain_range', 'hill', 'ridge'};

  /// Jeda antarpermintaan (kebijakan Nominatim: maks. 1 permintaan/detik).
  Duration jeda = const Duration(milliseconds: 1100);

  Future<List<HasilCariGunung>> cari(String kata) async {
    var q = kata.trim();
    if (q.length < 3) return const [];
    // "Gn. Kerinci" / "kerinci" → "gunung kerinci": nama puncak di OSM umumnya berawalan "Gunung".
    final tanpaAwalan = q.replaceFirst(RegExp(r'^(gunung|gn\.?|g\.)\s*', caseSensitive: false), '');
    q = 'gunung $tanpaAwalan';
    final hasil = await _cariSekali(q);
    if (hasil.isNotEmpty) return hasil;
    // Cadangan: tanpa awalan (mis. "Bukit Raya", "Puncak Jaya", "Lawu").
    await Future<void>.delayed(jeda);
    return _cariSekali(tanpaAwalan);
  }

  Future<List<HasilCariGunung>> _cariSekali(String q) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': q,
      'countrycodes': 'id',
      'format': 'jsonv2',
      'addressdetails': '1',
      'extratags': '1',
      // Hanya objek alam (puncak, gunung api, ...), bukan nama jalan/toko yang kebetulan sama.
      'layer': 'natural',
      'limit': '15',
    });
    final res = await _client.get(uri, headers: _header).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('OpenStreetMap ${res.statusCode}');
    final daftar = jsonDecode(res.body) as List;
    final hasil = <HasilCariGunung>[];
    for (final j in daftar.cast<Map<String, dynamic>>()) {
      if (j['category'] != 'natural' || !_jenisGunung.contains(j['type'])) continue;
      final alamat = (j['address'] as Map?)?.cast<String, dynamic>() ?? const {};
      final ekstra = (j['extratags'] as Map?)?.cast<String, dynamic>() ?? const {};
      final nama = (j['name'] as String?)?.trim();
      if (nama == null || nama.isEmpty) continue;
      hasil.add(
        HasilCariGunung(
          osmId: '${j['osm_type'] ?? 'n'}${j['osm_id']}',
          nama: _awalanAlami.hasMatch(nama) ? nama : 'Gunung $nama',
          provinsi: (alamat['state'] ?? alamat['province'] ?? 'Indonesia') as String,
          wilayah: (alamat['county'] ?? alamat['city'] ?? alamat['regency'] ?? alamat['municipality'] ?? '-') as String,
          pusat: LatLon(double.parse('${j['lat']}'), double.parse('${j['lon']}')),
          ketinggian: _ele(ekstra['ele']),
        ),
      );
    }
    // Satu puncak kadang tercatat ganda (mis. node "volcano" & "peak"): ambil yang pertama.
    final unik = <String>{};
    return [
      for (final h in hasil)
        if (unik.add('${h.nama.toLowerCase()}|${h.provinsi}|${h.pusat.lat.toStringAsFixed(2)}')) h,
    ];
  }

  /// Ketinggian dari model elevasi Open-Meteo, untuk puncak yang tidak punya tag `ele`.
  Future<int?> ketinggian(LatLon p) async {
    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/elevation', {
        'latitude': p.lat.toStringAsFixed(5),
        'longitude': p.lon.toStringAsFixed(5),
      });
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final e = (jsonDecode(res.body) as Map)['elevation'];
      return e is List && e.isNotEmpty ? (e.first as num).round() : null;
    } catch (_) {
      return null;
    }
  }

  /// Ketinggian banyak titik (Open-Meteo, maks. 100 titik per permintaan). Null bila gagal/offline.
  Future<List<double>?> ketinggianBanyak(List<LatLon> titik) async {
    final hasil = <double>[];
    try {
      for (var i = 0; i < titik.length; i += 100) {
        final bagian = titik.sublist(i, math.min(i + 100, titik.length));
        final uri = Uri.https('api.open-meteo.com', '/v1/elevation', {
          'latitude': bagian.map((p) => p.lat.toStringAsFixed(5)).join(','),
          'longitude': bagian.map((p) => p.lon.toStringAsFixed(5)).join(','),
        });
        final res = await _client.get(uri).timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) return null;
        final e = (jsonDecode(res.body) as Map)['elevation'];
        if (e is! List || e.length != bagian.length) return null;
        hasil.addAll(e.map((v) => (v as num).toDouble()));
      }
      return hasil;
    } catch (_) {
      return null;
    }
  }

  static int? _ele(Object? v) {
    if (v == null) return null;
    final angka = RegExp(r'[\d.]+').firstMatch('$v')?.group(0);
    final d = angka == null ? null : double.tryParse(angka);
    return d?.round();
  }
}

final cariGunungServiceProvider = Provider<CariGunungService>(
  (ref) => CariGunungService(ref.watch(httpClientProvider)),
);
