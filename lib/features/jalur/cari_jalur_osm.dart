import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../core/geo/geo.dart';
import '../../data/models/gunung.dart';
import '../../data/providers.dart';
import '../cuaca/cuaca_service.dart' show httpClientProvider;

/// Jalur pendakian yang disusun dari jalan setapak OpenStreetMap: garis dari bawah (ujung jaringan
/// jalan setapak) sampai titik terdekat puncak.
class JalurOsm {
  const JalurOsm({required this.nama, required this.garis, required this.panjangM, required this.akhirKePuncakM});

  final String nama;

  /// Bawah → puncak.
  final List<LatLon> garis;
  final double panjangM;

  /// Jarak ujung atas jalur ke titik puncak di katalog.
  final double akhirKePuncakM;
}

/// Cari jalan setapak (path/footway/track/steps) di sekitar puncak lewat Overpass API (data OpenStreetMap).
class CariJalurOsm {
  CariJalurOsm(this._client);

  final http.Client _client;

  static const _radiusM = 9000;

  Future<List<JalurOsm>> cari(Gunung g) async {
    final q =
        '[out:json][timeout:40];way["highway"~"^(path|footway|track|steps|bridleway)\$"]'
        '(around:$_radiusM,${g.pusat.lat},${g.pusat.lon});out body geom;';
    final res = await _client
        .post(
          Uri.https('overpass-api.de', '/api/interpreter'),
          headers: {'User-Agent': 'RopRenyMaps/1.0 (aplikasi navigasi pendakian)'},
          body: {'data': q},
        )
        .timeout(const Duration(seconds: 45));
    if (res.statusCode != 200) throw Exception('Overpass ${res.statusCode}');
    return susunJalurOsm(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>, g.pusat);
  }
}

/// Garis yang ujung atasnya lebih jauh dari ini dari puncak tidak dianggap jalur menuju puncak.
const maksAwalDariPuncakM = 1200.0;

/// Panjang minimum jalur pendakian yang ditawarkan.
const minPanjangJalurM = 1500.0;

/// Susun jalur pendakian dari hasil Overpass (`out body geom`): bangun graf jalan setapak, mulai dari
/// simpul terdekat puncak, lalu ambil hingga 3 rute terpanjang yang saling berbeda ke ujung-ujung jaringan.
List<JalurOsm> susunJalurOsm(Map<String, dynamic> json, LatLon puncak) {
  final titik = <int, LatLon>{};
  final tetangga = <int, Map<int, double>>{};
  final namaRuas = <(int, int), String>{};

  for (final e in (json['elements'] as List? ?? const [])) {
    if (e is! Map || e['type'] != 'way') continue;
    final ids = (e['nodes'] as List?)?.cast<int>();
    final geom = (e['geometry'] as List?)?.cast<Map>();
    if (ids == null || geom == null || ids.length != geom.length) continue;
    final nama = ((e['tags'] as Map?)?['name'] as String?)?.trim();
    for (var i = 0; i < ids.length; i++) {
      titik[ids[i]] = LatLon((geom[i]['lat'] as num).toDouble(), (geom[i]['lon'] as num).toDouble());
      if (i == 0) continue;
      final a = ids[i - 1], b = ids[i];
      final d = Geo.jarak(titik[a]!, titik[b]!);
      (tetangga[a] ??= {})[b] = d;
      (tetangga[b] ??= {})[a] = d;
      if (nama != null && nama.isNotEmpty) {
        namaRuas[(a, b)] = nama;
        namaRuas[(b, a)] = nama;
      }
    }
  }
  if (titik.isEmpty) return const [];

  // Simpul awal: terdekat ke puncak.
  final awal = titik.entries.reduce((x, y) => Geo.jarak(x.value, puncak) <= Geo.jarak(y.value, puncak) ? x : y);
  final awalKePuncak = Geo.jarak(awal.value, puncak);
  if (awalKePuncak > maksAwalDariPuncakM) return const [];

  // Dijkstra dari simpul dekat puncak.
  final jarak = <int, double>{awal.key: 0};
  final asal = <int, int>{};
  final antrean = PriorityQueue<(double, int)>((a, b) => a.$1.compareTo(b.$1))..add((0, awal.key));
  while (antrean.isNotEmpty) {
    final (d, u) = antrean.removeFirst();
    if (d > (jarak[u] ?? double.infinity)) continue;
    for (final MapEntry(key: v, value: w) in (tetangga[u] ?? const <int, double>{}).entries) {
      final nd = d + w;
      if (nd < (jarak[v] ?? double.infinity)) {
        jarak[v] = nd;
        asal[v] = u;
        antrean.add((nd, v));
      }
    }
  }

  // Ujung jaringan (simpul berderajat 1) yang cukup jauh = calon titik awal pendakian.
  final ujung = [
    for (final MapEntry(key: n, value: d) in jarak.entries)
      if (n != awal.key && (tetangga[n]?.length ?? 0) == 1 && d >= minPanjangJalurM) n,
  ]..sort((a, b) => jarak[b]!.compareTo(jarak[a]!));

  List<int> rute(int dari) {
    final r = <int>[dari];
    while (r.last != awal.key) {
      r.add(asal[r.last]!);
    }
    return r; // bawah → puncak
  }

  // Pilih hingga 3 rute yang tidak saling menumpang (> 60% ruas sama dianggap rute yang sama).
  final terpilih = <List<int>>[];
  for (final n in ujung) {
    final r = rute(n);
    final ruas = {for (var i = 1; i < r.length; i++) (r[i - 1], r[i])};
    final mirip = terpilih.any((t) {
      final lain = {for (var i = 1; i < t.length; i++) (t[i - 1], t[i])};
      final sama = ruas.where((x) => lain.contains(x) || lain.contains((x.$2, x.$1))).length;
      return sama > ruas.length * 0.6;
    });
    if (mirip) continue;
    terpilih.add(r);
    if (terpilih.length == 3) break;
  }

  var nomor = 0;
  return [
    for (final r in terpilih)
      () {
        // Nama: nama ruas terpanjang yang bernama di rute ini.
        final panjangNama = <String, double>{};
        for (var i = 1; i < r.length; i++) {
          final nm = namaRuas[(r[i - 1], r[i])];
          if (nm != null) panjangNama[nm] = (panjangNama[nm] ?? 0) + tetangga[r[i - 1]]![r[i]]!;
        }
        nomor++;
        final nama = panjangNama.isEmpty
            ? 'Jalur OSM $nomor'
            : panjangNama.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
        return JalurOsm(
          nama: nama,
          garis: [for (final n in r) titik[n]!],
          panjangM: jarak[r.first]!,
          akhirKePuncakM: awalKePuncak,
        );
      }(),
  ];
}

final cariJalurOsmProvider = Provider<CariJalurOsm>((ref) => CariJalurOsm(ref.watch(httpClientProvider)));

/// Jalur OSM untuk satu gunung (dicari sekali per sesi; gagal/offline → error).
final jalurOsmProvider = FutureProvider.family<List<JalurOsm>, String>((ref, gunungId) async {
  final g = ref.read(gunungProvider(gunungId));
  if (g == null) return const [];
  return ref.read(cariJalurOsmProvider).cari(g);
});
