import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/peta/map/peta_offline_service.dart';
import 'katalog/katalog.dart';
import 'models/gunung.dart';
import 'models/jalur.dart';
import 'db/database.dart';
import 'repositories/gunung_repository.dart';

/// Diisi di main() lewat override, setelah SharedPreferences dimuat.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider harus di-override di main()'),
);

final gunungRepositoryProvider = Provider<GunungRepository>((ref) => const KatalogGunungRepository());

final petaOfflineServiceProvider = Provider<PetaOfflineService>((ref) => const MapLibreOfflineService());

/// Daftar gunung beserta status paket peta offline-nya (dibaca dari MapLibre offline manager).
final daftarGunungProvider = NotifierProvider<DaftarGunungNotifier, List<Gunung>>(DaftarGunungNotifier.new);

final gunungProvider = Provider.family<Gunung?, String>((ref, id) {
  for (final g in ref.watch(daftarGunungProvider)) {
    if (g.id == id) return g;
  }
  return null;
});

final jalurGunungProvider = Provider.family<List<Jalur>, String>(
  (ref, gunungId) => ref.watch(gunungRepositoryProvider).jalurGunung(gunungId),
);

final jalurProvider = Provider.family<Jalur?, String>(
  (ref, jalurId) => ref.watch(gunungRepositoryProvider).jalur(jalurId),
);

/// Total ruang terpakai oleh paket yang sudah diunduh (MB).
final penyimpananTerpakaiProvider = Provider<int>((ref) {
  return ref.watch(daftarGunungProvider).where((g) => g.siapOffline).fold(0, (sum, g) => sum + g.ukuranPaketMb) +
      1; // cache cuaca, database & metadata
});

/// Unduh / hapus paket peta offline per gunung.
class DaftarGunungNotifier extends Notifier<List<Gunung>> {
  final _langganan = <String, StreamSubscription<ProgresUnduh>>{};
  Map<String, int> _region = {};

  PetaOfflineService get _offline => ref.read(petaOfflineServiceProvider);

  static String _kunciUkuran(String id) => 'paket.$id.bytes';

  @override
  List<Gunung> build() {
    ref.onDispose(() {
      for (final s in _langganan.values) {
        s.cancel();
      }
    });
    Future.microtask(_muatStatus);
    return [...ref.read(gunungRepositoryProvider).semuaGunung(), ..._bacaKustom()];
  }

  static const _kunciKustom = 'gunung.kustom';

  /// Gunung tambahan pengguna dari pencarian OpenStreetMap (hanya peta dasar, tanpa data jalur).
  List<Gunung> _bacaKustom() {
    final s = ref.read(sharedPreferencesProvider).getString(_kunciKustom);
    if (s == null) return const [];
    try {
      return [for (final j in jsonDecode(s) as List) Gunung.fromJson(j as Map<String, dynamic>)];
    } catch (_) {
      return const [];
    }
  }

  void _simpanKustom() => ref
      .read(sharedPreferencesProvider)
      .setString(
        _kunciKustom,
        jsonEncode([
          for (final g in state)
            if (g.dariOsm) g.toJson(),
        ]),
      );

  /// Menambahkan gunung dari OpenStreetMap; tidak menggandakan bila sudah ada.
  void tambahKustom(Gunung g) {
    if (state.any((x) => x.id == g.id)) return;
    state = [...state, g];
    _simpanKustom();
  }

  /// Menghapus gunung tambahan (beserta paket peta offline-nya bila ada).
  Future<void> hapusKustom(String id) async {
    await hapus(id);
    state = [
      for (final g in state)
        if (g.id != id) g,
    ];
    _simpanKustom();
  }

  Future<void> _muatStatus() async {
    try {
      _region = await _offline.daftar();
    } catch (_) {
      _region = {};
    }
    final prefs = ref.read(sharedPreferencesProvider);
    state = [
      for (final g in state)
        _region.containsKey(g.id)
            ? g.copyWith(
                status: StatusPaket.diunduh,
                progres: 1,
                ukuranPaketMb: _mb(prefs.getInt(_kunciUkuran(g.id))) ?? g.ukuranPaketMb,
              )
            : g,
    ];
  }

  static int? _mb(int? bytes) => bytes == null || bytes == 0 ? null : (bytes / (1024 * 1024)).ceil();

  /// Mengunduh paket; mengembalikan pesan galat bila gagal.
  Future<String?> unduh(String id) async {
    if (!_offline.didukung) return 'Unduhan peta offline hanya tersedia di aplikasi Android/iOS.';
    final g = state.firstWhere((g) => g.id == id);
    _ubah(id, (g) => g.copyWith(status: StatusPaket.mengunduh, progres: 0));
    final selesai = Completer<String?>();
    _langganan[id] = _offline
        .unduh(g)
        .listen(
          (p) {
            _ubah(id, (g) => g.copyWith(progres: p.progres));
            if (p.bytes > 0) ref.read(sharedPreferencesProvider).setInt(_kunciUkuran(id), p.bytes);
          },
          onError: (Object e) {
            _ubah(id, (g) => g.copyWith(status: StatusPaket.tersedia, progres: 0));
            if (!selesai.isCompleted) selesai.complete('Unduhan gagal. Pastikan ada koneksi internet. ($e)');
          },
          onDone: () async {
            _langganan.remove(id);
            if (selesai.isCompleted) return;
            await _muatStatus();
            selesai.complete(null);
          },
        );
    return selesai.future;
  }

  /// Menghapus paket peta dari perangkat.
  Future<void> hapus(String id) async {
    await _langganan.remove(id)?.cancel();
    final region = _region[id];
    if (region != null) await _offline.hapus(region);
    await ref.read(sharedPreferencesProvider).remove(_kunciUkuran(id));
    _ubah(id, (g) => g.copyWith(status: StatusPaket.tersedia, progres: 0));
    _region.remove(id);
  }

  void _ubah(String id, Gunung Function(Gunung) f) {
    state = [for (final g in state) g.id == id ? f(g) : g];
  }
}

final totalPenyimpananMbProvider = Provider<int>((ref) => Katalog.totalPenyimpananMb);

/// Database lokal (rekaman, waypoint, jalur impor).
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
