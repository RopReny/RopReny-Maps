import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/peta/map/mapbox_offline.dart';
import '../features/peta/map/mesin_peta.dart';
import '../features/peta/map/peta_offline_service.dart';
import '../features/peta/map/satelit_offline.dart';
import 'katalog/katalog.dart';
import 'models/gunung.dart';
import 'models/jalur.dart';
import 'db/database.dart';
import 'jalur_pengguna.dart';
import 'repositories/gunung_repository.dart';

/// Diisi di main() lewat override, setelah SharedPreferences dimuat.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider harus di-override di main()'),
);

final gunungRepositoryProvider = Provider<GunungRepository>((ref) => const KatalogGunungRepository());

/// Paket peta Standar offline (Mapbox Outdoors); tidak tersedia bila di-build tanpa token Mapbox.
final petaOfflineServiceProvider = Provider<PetaOfflineService>(
  (ref) => mapboxTersedia ? const MapboxStandarOffline() : const PetaOfflineTidakTersedia(),
);

/// Daftar gunung beserta status paket peta offline-nya (dibaca dari penyimpanan offline Mapbox).
final daftarGunungProvider = NotifierProvider<DaftarGunungNotifier, List<Gunung>>(DaftarGunungNotifier.new);

final gunungProvider = Provider.family<Gunung?, String>((ref, id) {
  for (final g in ref.watch(daftarGunungProvider)) {
    if (g.id == id) return g;
  }
  return null;
});

/// Jalur buatan pengguna (GPX/KML/rekaman) yang tersimpan di database.
final jalurPenggunaDbProvider = StreamProvider<List<JalurPenggunaData>>(
  (ref) => ref.watch(databaseProvider).semuaJalurPengguna(),
);

/// Jalur katalog + jalur buatan pengguna. Kode huruf jalur buatan melanjutkan katalog (D, E, ...).
final jalurGunungProvider = Provider.family<List<Jalur>, String>((ref, gunungId) {
  final katalog = ref.watch(gunungRepositoryProvider).jalurGunung(gunungId);
  final pengguna = (ref.watch(jalurPenggunaDbProvider).value ?? const []).where((d) => d.gunungId == gunungId);
  if (pengguna.isEmpty) return katalog;
  var i = katalog.length;
  return [...katalog, for (final d in pengguna) jalurDariPengguna(d, kode: String.fromCharCode(65 + i++))];
});

final jalurProvider = Provider.family<Jalur?, String>((ref, jalurId) {
  if (!jalurBuatanPengguna(jalurId)) return ref.watch(gunungRepositoryProvider).jalur(jalurId);
  final id = idDbJalurPengguna(jalurId);
  final d = (ref.watch(jalurPenggunaDbProvider).value ?? const []).where((d) => d.id == id).firstOrNull;
  if (d == null) return null;
  return ref.watch(jalurGunungProvider(d.gunungId)).where((j) => j.id == jalurId).firstOrNull;
});

/// Total ruang terpakai oleh paket yang sudah diunduh (MB).
final penyimpananTerpakaiProvider = Provider<int>((ref) {
  final standar = ref.watch(daftarGunungProvider).where((g) => g.siapOffline).fold(0, (s, g) => s + g.ukuranPaketMb);
  final satelit = ref.watch(paketSatelitProvider).values.where((p) => p.siap).fold(0, (s, p) => s + p.mb);
  return standar + satelit;
});

/// Unduh / hapus paket peta offline per gunung.
class DaftarGunungNotifier extends Notifier<List<Gunung>> {
  final _sibuk = <String>{};

  PetaOfflineService get _offline => ref.read(petaOfflineServiceProvider);

  static String _kunciUkuran(String id) => 'paket.$id.bytes';

  @override
  List<Gunung> build() {
    Future.microtask(muatUlangStatus);
    // Jumlah jalur ikut bertambah saat pengguna membuat/menghapus jalur sendiri.
    ref.listen(jalurPenggunaDbProvider, (_, n) => state = _denganJalurPengguna(state, n.value ?? const []));
    return _denganJalurPengguna([
      ...ref.read(gunungRepositoryProvider).semuaGunung(),
      ..._bacaKustom(),
    ], ref.read(jalurPenggunaDbProvider).value ?? const []);
  }

  List<Gunung> _denganJalurPengguna(List<Gunung> daftar, List<JalurPenggunaData> pengguna) {
    final repo = ref.read(gunungRepositoryProvider);
    return [
      for (final g in daftar)
        g.copyWith(jumlahJalur: repo.jalurGunung(g.id).length + pengguna.where((d) => d.gunungId == g.id).length),
    ];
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
  Future<String?> hapusKustom(String id) async {
    final galat = await hapus(id);
    if (galat != null) return galat;
    final satelit = ref.read(paketSatelitProvider.notifier);
    final galatSatelit = await satelit.hapus(id);
    if (galatSatelit != null) return galatSatelit;
    state = [
      for (final g in state)
        if (g.id != id) g,
    ];
    _simpanKustom();
    return null;
  }

  /// Baca ulang status paket peta offline (tarik-untuk-memuat-ulang).
  Future<void> muatUlangStatus() async {
    final Map<String, int> region;
    try {
      region = await _offline.daftar();
    } catch (_) {
      return;
    }
    if (!ref.mounted) return;
    state = [
      for (final g in state)
        if (_sibuk.contains(g.id)) g else _statusPaket(g, region[g.id]),
    ];
  }

  Gunung _statusPaket(Gunung g, int? bytes) {
    if (bytes == null) return g.copyWith(status: StatusPaket.tersedia, progres: 0);
    final ukuran = bytes > 0 ? bytes : ref.read(sharedPreferencesProvider).getInt(_kunciUkuran(g.id));
    return g.copyWith(
      status: StatusPaket.diunduh,
      progres: 1,
      ukuranPaketMb: ukuran == null || ukuran <= 0 ? g.ukuranPaketMb : (ukuran / (1024 * 1024)).ceil(),
    );
  }

  Future<String?> unduh(String id) async {
    if (!_offline.didukung) {
      return mapboxTersedia
          ? 'Unduhan offline memerlukan Android atau iOS.'
          : 'Token Mapbox belum disertakan dalam build aplikasi.';
    }
    final awal = state.firstWhere((g) => g.id == id);
    if (!_sibuk.add(id)) return 'Paket ini sedang diproses.';
    _ubah(id, (g) => g.copyWith(status: StatusPaket.mengunduh, progres: 0));
    try {
      await for (final p in _offline.unduh(awal)) {
        if (!ref.mounted) return 'Unduhan terhenti.';
        _ubah(id, (g) => g.copyWith(progres: p.progres));
      }
      final bytes = (await _offline.daftar())[id];
      if (!ref.mounted) return 'Unduhan terhenti.';
      _ubah(id, (g) => _statusPaket(g, bytes));
      if (bytes == null) return 'Paket belum terkonfirmasi tersimpan. Coba unduh ulang.';
      if (bytes > 0) await ref.read(sharedPreferencesProvider).setInt(_kunciUkuran(id), bytes);
      return null;
    } catch (e) {
      if (ref.mounted) _ubah(id, (g) => g.copyWith(status: awal.status, progres: awal.progres));
      if (e is UnduhanDibatalkan || _dibatalkan.remove(id)) return 'Unduhan peta dibatalkan.';
      return 'Gagal mengunduh atau memeriksa paket peta. ($e)';
    } finally {
      _sibuk.remove(id);
    }
  }

  final _dibatalkan = <String>{};

  /// Batalkan unduhan yang sedang berjalan (data setengah jadi ikut dihapus).
  Future<void> batalkan(String id) async {
    if (state.where((g) => g.id == id).firstOrNull?.status != StatusPaket.mengunduh) return;
    _dibatalkan.add(id);
    await _offline.batal(id);
  }

  Future<String?> hapus(String id) async {
    if (!_sibuk.add(id)) return 'Tunggu proses paket peta selesai.';
    try {
      if (_offline.didukung && (await _offline.daftar()).containsKey(id)) await _offline.hapus(id);
      await ref.read(sharedPreferencesProvider).remove(_kunciUkuran(id));
      _ubah(id, (g) => g.copyWith(status: StatusPaket.tersedia, progres: 0));
      return null;
    } catch (e) {
      return 'Gagal menghapus paket peta. ($e)';
    } finally {
      _sibuk.remove(id);
    }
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
