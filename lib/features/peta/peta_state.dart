import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/geo.dart';
import '../../data/db/database.dart';
import '../../data/models/jalur.dart';
import '../../data/providers.dart';

/// Jenis peta: standar (topografi Outdoors), satelit datar, atau satelit 3D dengan gunung timbul — semuanya Mapbox.
enum JenisPeta {
  topografi,
  satelit,
  tigaDimensi;

  /// Memakai citra satelit Mapbox (Satelit & 3D).
  bool get pakaiSatelit => this != topografi;
}

/// Pilihan jenis & lapisan peta (layar 10).
class LapisanPeta {
  const LapisanPeta({
    this.jenis = JenisPeta.topografi,
    this.kontur = true,
    this.mataAir = true,
    this.jalurAlternatif = true,
    this.sinyal = true,
    this.rawan = false,
  });

  final JenisPeta jenis;
  final bool kontur;
  final bool mataAir;
  final bool jalurAlternatif;
  final bool sinyal;
  final bool rawan;

  int get jumlahAktif => [mataAir, jalurAlternatif].where((b) => b).length;

  LapisanPeta copyWith({
    JenisPeta? jenis,
    bool? kontur,
    bool? mataAir,
    bool? jalurAlternatif,
    bool? sinyal,
    bool? rawan,
  }) => LapisanPeta(
    jenis: jenis ?? this.jenis,
    kontur: kontur ?? this.kontur,
    mataAir: mataAir ?? this.mataAir,
    jalurAlternatif: jalurAlternatif ?? this.jalurAlternatif,
    sinyal: sinyal ?? this.sinyal,
    rawan: rawan ?? this.rawan,
  );
}

final lapisanPetaProvider = NotifierProvider<LapisanPetaNotifier, LapisanPeta>(LapisanPetaNotifier.new);

class LapisanPetaNotifier extends Notifier<LapisanPeta> {
  static const _kunciJenis = 'peta.jenis';

  /// Jenis peta (standar / satelit 3D) diingat antar sesi.
  @override
  LapisanPeta build() {
    final nama = ref.read(sharedPreferencesProvider).getString(_kunciJenis);
    return LapisanPeta(jenis: JenisPeta.values.where((j) => j.name == nama).firstOrNull ?? JenisPeta.topografi);
  }

  void terapkan(LapisanPeta l) {
    state = l;
    ref.read(sharedPreferencesProvider).setString(_kunciJenis, l.jenis.name);
  }
}

/// Kategori titik yang ditandai di lapangan. Disimpan menurut `name`, jadi urutan boleh berubah.
/// Saat rekaman dijadikan jalur, kategori menjadi jenis pos jalur ([jenisPos]).
enum KategoriTitik {
  pos('Pos', JenisPos.pos),
  basecamp('Basecamp', JenisPos.basecamp),
  sumberAir('Sumber Air', JenisPos.sumberAir),
  tenda('Area Tenda / Bivak', JenisPos.camp),
  shelter('Shelter / Pondok', JenisPos.shelter),
  persimpangan('Persimpangan', JenisPos.persimpangan),
  sinyal('Ada Sinyal HP', JenisPos.sinyal),
  bahaya('Bahaya / Longsor', JenisPos.bahaya),
  foto('Spot Foto', JenisPos.pemandangan),
  istirahat('Tempat Istirahat', JenisPos.pos),
  puncak('Puncak', JenisPos.puncak);

  const KategoriTitik(this.label, this.jenisPos);

  final String label;
  final JenisPos jenisPos;

  static KategoriTitik dariNama(String nama) => values.where((k) => k.name == nama).firstOrNull ?? istirahat;
}

/// Waypoint pribadi dari database lokal (layar 11).
final waypointDbProvider = StreamProvider<List<Waypoint>>((ref) => ref.watch(databaseProvider).semuaWaypoint());

/// Titik yang ditandai di satu gunung — hanya ini yang tampil di peta & pilihan tujuan gunung itu.
/// Titik versi lama (tanpa gunung) ikut tampil bila letaknya ≤ 20 km dari puncak.
final titikGunungProvider = Provider.family<List<Waypoint>, String>((ref, gunungId) {
  final semua = ref.watch(waypointDbProvider).value ?? const <Waypoint>[];
  final pusat = ref.watch(gunungProvider(gunungId))?.pusat;
  return [
    for (final w in semua)
      if (w.gunungId == gunungId ||
          (w.gunungId == null && pusat != null && Geo.jarak(LatLon(w.lat, w.lon), pusat) <= 20000))
        w,
  ];
});

/// Mode rotasi peta: utara di atas atau mengikuti arah hadap.
final ikutiArahProvider = NotifierProvider<IkutiArahNotifier, bool>(IkutiArahNotifier.new);

class IkutiArahNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// Jenis layar peringatan (layar 12), dari parameter kueri `?peringatan=`.
enum JenisPeringatan {
  percabangan,
  salahJalur,
  keluarJalur,
  simulasi;

  static JenisPeringatan dari(String? v) => switch (v) {
    'percabangan' => percabangan,
    'keluar-jalur' => keluarJalur,
    'salah-jalur' => salahJalur,
    _ => simulasi,
  };
}
