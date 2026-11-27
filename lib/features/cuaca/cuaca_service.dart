import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:material_symbols_icons/symbols.dart';

import '../../core/geo/geo.dart';
import '../../data/models/jalur.dart';
import '../../data/providers.dart';
import '../navigasi/waktu_terang_provider.dart';

/// Kondisi cuaca dari kode WMO (Open-Meteo).
({String label, IconData ikon}) kondisiWmo(int kode) => switch (kode) {
  0 => (label: 'Cerah', ikon: Symbols.wb_sunny),
  1 => (label: 'Cerah Berawan', ikon: Symbols.partly_cloudy_day),
  2 => (label: 'Berawan', ikon: Symbols.partly_cloudy_day),
  3 => (label: 'Mendung', ikon: Symbols.cloud),
  45 || 48 => (label: 'Kabut', ikon: Symbols.foggy),
  >= 51 && <= 57 => (label: 'Gerimis', ikon: Symbols.rainy_light),
  >= 61 && <= 67 => (label: 'Hujan', ikon: Symbols.rainy),
  >= 71 && <= 77 => (label: 'Salju', ikon: Symbols.ac_unit),
  >= 80 && <= 82 => (label: 'Hujan Lokal', ikon: Symbols.rainy_heavy),
  >= 95 => (label: 'Badai Petir', ikon: Symbols.thunderstorm),
  _ => (label: 'Berawan', ikon: Symbols.cloud),
};

String arahAngin(num derajat) {
  const k = ['U', 'TL', 'T', 'TG', 'S', 'BD', 'B', 'BL'];
  return k[((derajat % 360) / 45).round() % 8];
}

class CuacaJam {
  const CuacaJam({
    required this.waktu,
    required this.suhu,
    required this.kode,
    required this.hujanPersen,
    required this.angin,
  });

  final DateTime waktu;
  final double suhu;
  final int kode;
  final int hujanPersen;
  final double angin;

  Map<String, dynamic> toJson() => {'w': waktu.toIso8601String(), 's': suhu, 'k': kode, 'h': hujanPersen, 'a': angin};

  factory CuacaJam.fromJson(Map<String, dynamic> j) => CuacaJam(
    waktu: DateTime.parse(j['w'] as String),
    suhu: (j['s'] as num).toDouble(),
    kode: j['k'] as int,
    hujanPersen: j['h'] as int,
    angin: (j['a'] as num).toDouble(),
  );
}

/// Prakiraan untuk satu zona ketinggian (basecamp / camp / puncak).
class CuacaZona {
  const CuacaZona({
    required this.nama,
    required this.label,
    required this.elevasi,
    required this.suhu,
    required this.sensasi,
    required this.lembap,
    required this.angin,
    required this.arahAngin,
    required this.kode,
    required this.uv,
    required this.perJam,
    this.waktu,
  });

  /// Waktu kondisi "saat ini" dari model (Open-Meteo memperbarui tiap 15 menit).
  final DateTime? waktu;

  final String nama;
  final String label;
  final int elevasi;
  final double suhu;
  final double sensasi;
  final int lembap;
  final double angin;
  final double arahAngin;
  final int kode;
  final double uv;
  final List<CuacaJam> perJam;

  double get suhuMin24 => perJam.take(24).map((j) => j.suhu).fold(suhu, (a, b) => b < a ? b : a);
  double get anginMaks24 => perJam.take(24).map((j) => j.angin).fold(angin, (a, b) => b > a ? b : a);
  int get hujanMaks24 => perJam.take(24).map((j) => j.hujanPersen).fold(0, (a, b) => b > a ? b : a);

  Map<String, dynamic> toJson() => {
    'n': nama,
    'l': label,
    'e': elevasi,
    's': suhu,
    'sn': sensasi,
    'lb': lembap,
    'a': angin,
    'aa': arahAngin,
    'k': kode,
    'uv': uv,
    if (waktu != null) 't': waktu!.toIso8601String(),
    'j': [for (final j in perJam) j.toJson()],
  };

  factory CuacaZona.fromJson(Map<String, dynamic> j) => CuacaZona(
    nama: j['n'] as String,
    label: j['l'] as String,
    elevasi: j['e'] as int,
    suhu: (j['s'] as num).toDouble(),
    sensasi: (j['sn'] as num).toDouble(),
    lembap: j['lb'] as int,
    angin: (j['a'] as num).toDouble(),
    arahAngin: (j['aa'] as num).toDouble(),
    kode: j['k'] as int,
    uv: (j['uv'] as num).toDouble(),
    waktu: j['t'] == null ? null : DateTime.parse(j['t'] as String),
    perJam: [for (final x in j['j'] as List) CuacaJam.fromJson(x as Map<String, dynamic>)],
  );
}

class CuacaGunung {
  const CuacaGunung({required this.diambil, required this.zona, this.memuat = false, this.offline = false});

  final DateTime diambil;

  /// Sedang mengambil data terbaru di latar.
  final bool memuat;

  /// Pembaruan terakhir gagal (tanpa sinyal) — data yang tampil adalah cache.
  final bool offline;

  CuacaGunung salin({bool? memuat, bool? offline}) =>
      CuacaGunung(diambil: diambil, zona: zona, memuat: memuat ?? this.memuat, offline: offline ?? this.offline);

  /// Urut dari puncak ke basecamp.
  final List<CuacaZona> zona;

  CuacaZona get puncak => zona.first;
}

typedef TitikZona = ({String nama, String label, LatLon lokasi, int elevasi});

/// Tiga zona ketinggian dari jalur pertama gunung: puncak, camp tengah, basecamp.
List<TitikZona> zonaGunung(List<Jalur> jalur) {
  if (jalur.isEmpty) return const [];
  final pos = jalur.first.pos.where((p) => p.lokasi != null).toList();
  if (pos.length < 2) return const [];
  final puncak = pos.last, basecamp = pos.first;
  final tengah = pos.where((p) => p.jenis == JenisPos.sumberAir).lastOrNull ?? pos[pos.length ~/ 2];
  return [
    (nama: puncak.nama, label: 'Puncak', lokasi: puncak.lokasi!, elevasi: puncak.elevasi),
    (nama: tengah.nama, label: 'Camp Area', lokasi: tengah.lokasi!, elevasi: tengah.elevasi),
    (nama: basecamp.nama, label: 'Awal Jalur', lokasi: basecamp.lokasi!, elevasi: basecamp.elevasi),
  ];
}

/// Mengambil prakiraan Open-Meteo (tanpa API key) dan menyimpannya sebagai cache offline.
class CuacaService {
  CuacaService(this._client, {DateTime Function()? jam}) : _jam = jam ?? DateTime.now;

  final http.Client _client;

  /// Jam untuk memotong prakiraan per jam yang sudah lewat (bisa diganti di pengujian).
  final DateTime Function() _jam;

  Future<CuacaGunung> ambil(List<TitikZona> zona) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': zona.map((z) => z.lokasi.lat.toStringAsFixed(4)).join(','),
      'longitude': zona.map((z) => z.lokasi.lon.toStringAsFixed(4)).join(','),
      // Elevasi pos dipakai Open-Meteo untuk koreksi suhu terhadap ketinggian.
      'elevation': zona.map((z) => z.elevasi).join(','),
      'current':
          'temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,wind_direction_10m,weather_code,uv_index',
      'hourly': 'temperature_2m,precipitation_probability,weather_code,wind_speed_10m',
      'forecast_days': '3',
      'timezone': 'auto',
    });
    final res = await _client.get(uri).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw Exception('Open-Meteo ${res.statusCode}');
    final body = jsonDecode(res.body);
    final daftar = body is List ? body : [body];
    final sekarang = _jam();
    return CuacaGunung(
      diambil: DateTime.now(),
      zona: [for (var i = 0; i < zona.length; i++) _zona(zona[i], daftar[i] as Map<String, dynamic>, sekarang)],
    );
  }

  CuacaZona _zona(TitikZona z, Map<String, dynamic> j, DateTime sekarang) {
    final c = j['current'] as Map<String, dynamic>;
    final h = j['hourly'] as Map<String, dynamic>;
    final waktu = (h['time'] as List).cast<String>();
    final jam = <CuacaJam>[];
    for (var i = 0; i < waktu.length; i++) {
      final w = DateTime.parse(waktu[i]);
      if (w.isBefore(sekarang.subtract(const Duration(hours: 1)))) continue;
      jam.add(
        CuacaJam(
          waktu: w,
          suhu: ((h['temperature_2m'] as List)[i] as num).toDouble(),
          kode: ((h['weather_code'] as List)[i] as num).toInt(),
          hujanPersen: (((h['precipitation_probability'] as List)[i] as num?) ?? 0).toInt(),
          angin: ((h['wind_speed_10m'] as List)[i] as num).toDouble(),
        ),
      );
    }
    return CuacaZona(
      nama: z.nama,
      label: z.label,
      elevasi: z.elevasi,
      suhu: (c['temperature_2m'] as num).toDouble(),
      sensasi: (c['apparent_temperature'] as num).toDouble(),
      lembap: (c['relative_humidity_2m'] as num).toInt(),
      angin: (c['wind_speed_10m'] as num).toDouble(),
      arahAngin: (c['wind_direction_10m'] as num).toDouble(),
      kode: (c['weather_code'] as num).toInt(),
      uv: ((c['uv_index'] as num?) ?? 0).toDouble(),
      waktu: DateTime.tryParse('${c['time'] ?? ''}'),
      perJam: jam,
    );
  }
}

final httpClientProvider = Provider<http.Client>((ref) {
  final c = http.Client();
  ref.onDispose(c.close);
  return c;
});

final cuacaServiceProvider = Provider<CuacaService>(
  (ref) => CuacaService(ref.watch(httpClientProvider), jam: ref.watch(jamSekarangProvider)),
);

/// Selang pembaruan otomatis cuaca selama aplikasi terbuka. Null = mati (dipakai di test).
/// Open-Meteo memperbarui kondisi terkini tiap 15 menit, jadi 10 menit cukup untuk selalu segar.
final intervalCuacaProvider = Provider<Duration?>((ref) => const Duration(minutes: 10));

/// Detak tiap menit agar label "x menit lalu" ikut berjalan.
final detakMenitProvider = StreamProvider<DateTime>((ref) {
  if (ref.watch(intervalCuacaProvider) == null) return Stream.value(DateTime.now());
  return Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now());
});

final cuacaProvider = AsyncNotifierProvider.family<CuacaNotifier, CuacaGunung?, String>(CuacaNotifier.new);

/// Cache dulu (offline-first), lalu langsung ambil data terbaru bila ada internet,
/// diulang tiap [intervalCuacaProvider] dan saat aplikasi dibuka kembali.
class CuacaNotifier extends AsyncNotifier<CuacaGunung?> {
  CuacaNotifier(this.gunungId);

  final String gunungId;

  /// Data dianggap basi setelah ini dan diambil ulang saat layar/aplikasi dibuka.
  static const basi = Duration(minutes: 5);

  String get _kunci => 'cuaca.$gunungId';
  bool _diLatar = false;
  Future<String?>? _berjalan;

  @override
  Future<CuacaGunung?> build() async {
    final interval = ref.watch(intervalCuacaProvider);
    if (interval != null) {
      final timer = Timer.periodic(interval, (_) {
        if (!_diLatar) perbarui(diam: true);
      });
      final siklus = AppLifecycleListener(
        onHide: () => _diLatar = true,
        onShow: () {
          _diLatar = false;
          final d = state.value;
          if (d == null || DateTime.now().difference(d.diambil) > basi) perbarui(diam: true);
        },
      );
      ref.onDispose(() {
        timer.cancel();
        siklus.dispose();
      });
    }
    final cache = _bacaCache();
    if (cache == null || DateTime.now().difference(cache.diambil) > basi) {
      Future.microtask(() => perbarui(diam: true));
    }
    return cache;
  }

  CuacaGunung? _bacaCache() {
    final s = ref.read(sharedPreferencesProvider).getString(_kunci);
    if (s == null) return null;
    try {
      final j = jsonDecode(s) as Map<String, dynamic>;
      return CuacaGunung(
        diambil: DateTime.parse(j['d'] as String),
        zona: [for (final z in j['z'] as List) CuacaZona.fromJson(z as Map<String, dynamic>)],
      );
    } catch (_) {
      return null;
    }
  }

  /// Mengambil data baru. [diam] = jangan ubah state ke galat bila gagal (mis. tanpa sinyal).
  Future<String?> perbarui({bool diam = false}) => _berjalan ??= _ambil(diam).whenComplete(() => _berjalan = null);

  Future<String?> _ambil(bool diam) async {
    final zona = zonaGunung(ref.read(jalurGunungProvider(gunungId)));
    if (zona.isEmpty) return 'Belum ada titik koordinat untuk gunung ini.';
    final lama = state.value;
    if (lama != null) state = AsyncData(lama.salin(memuat: true));
    try {
      final data = await ref.read(cuacaServiceProvider).ambil(zona);
      await ref
          .read(sharedPreferencesProvider)
          .setString(
            _kunci,
            jsonEncode({
              'd': data.diambil.toIso8601String(),
              'z': [for (final z in data.zona) z.toJson()],
            }),
          );
      state = AsyncData(data);
      return null;
    } catch (e) {
      if (lama != null) {
        state = AsyncData(lama.salin(memuat: false, offline: true));
      } else if (!diam) {
        state = AsyncError(e, StackTrace.current);
      }
      return 'Tidak bisa memperbarui cuaca (tanpa sinyal?). Menampilkan data tersimpan.';
    }
  }
}

String waktuLalu(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} menit lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  return '${d.inDays} hari lalu';
}
