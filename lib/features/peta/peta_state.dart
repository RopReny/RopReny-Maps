import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/database.dart';
import '../../data/providers.dart';

enum JenisPeta { topografi, satelit }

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
  @override
  LapisanPeta build() => const LapisanPeta();

  void terapkan(LapisanPeta l) => state = l;
}

enum KategoriTitik {
  sumberAir('Sumber Air'),
  tenda('Area Tenda / Bivak'),
  bahaya('Bahaya / Longsor'),
  foto('Spot Foto'),
  istirahat('Tempat Istirahat');

  const KategoriTitik(this.label);

  final String label;
}

/// Waypoint pribadi dari database lokal (layar 11).
final waypointDbProvider = StreamProvider<List<Waypoint>>((ref) => ref.watch(databaseProvider).semuaWaypoint());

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
