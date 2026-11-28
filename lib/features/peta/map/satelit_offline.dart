import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/gunung.dart';
import 'mapbox_offline.dart';
import 'mesin_peta.dart';
import 'peta_offline_service.dart';

/// Paket peta satelit offline per gunung (Mapbox): citra satelit + jalan/label + data ketinggian 3D
/// untuk area yang sama dengan paket peta standar. Dipakai jenis peta Satelit maupun 3D tanpa sinyal.
const zoomMinSatelit = 10;

/// Zoom 16 ≈ 2,4 m/piksel: atap & jalan setapak terbaca. Zoom 17 melipatgandakan ukuran ±4×.
const zoomMaksSatelit = 16;

/// Data ketinggian untuk gunung timbul 3D (ikut diunduh dalam paket).
const tilesetKetinggian = 'mapbox://mapbox.mapbox-terrain-dem-v1';

/// Perkiraan ukuran paket satelit sebelum diunduh (MB).
const perkiraanSatelitMb = 45;

String _idRegion(String gunungId) => 'sat-$gunungId';

abstract interface class SatelitOfflineService {
  bool get didukung;

  /// gunungId → ukuran paket satelit tersimpan (byte).
  Future<Map<String, int>> daftar();

  Stream<ProgresUnduh> unduh(Gunung g);

  Future<void> hapus(String gunungId);

  /// Hentikan unduhan yang sedang berjalan; [unduh] lalu berakhir dengan galat "dibatalkan".
  Future<void> batal(String gunungId);
}

class MapboxSatelitOffline implements SatelitOfflineService {
  const MapboxSatelitOffline();

  @override
  bool get didukung => mapboxOfflineDidukung;

  @override
  Future<Map<String, int>> daftar() => daftarPaketMapbox('sat-');

  @override
  Stream<ProgresUnduh> unduh(Gunung g) => unduhPaketMapbox(
    idRegion: _idRegion(g.id),
    gunung: g,
    gaya: gayaSatelitMapbox,
    zoomMin: zoomMinSatelit,
    zoomMaks: zoomMaksSatelit,
    tilesetTambahan: const [tilesetKetinggian],
  );

  @override
  Future<void> hapus(String gunungId) => hapusPaketMapbox(_idRegion(gunungId));

  @override
  Future<void> batal(String gunungId) => batalkanUnduhMapbox(_idRegion(gunungId));
}

final satelitOfflineServiceProvider = Provider<SatelitOfflineService>((ref) => const MapboxSatelitOffline());

/// Status paket satelit satu gunung.
class PaketSatelit {
  const PaketSatelit({this.progres = 0, this.bytes = 0, this.mengunduh = false});

  /// 0–1; 1 = tersimpan lengkap.
  final double progres;
  final int bytes;
  final bool mengunduh;

  bool get siap => progres >= 1 && !mengunduh;
  int get mb => bytes == 0 ? perkiraanSatelitMb : (bytes / (1024 * 1024)).ceil();
}

final paketSatelitProvider = NotifierProvider<PaketSatelitNotifier, Map<String, PaketSatelit>>(
  PaketSatelitNotifier.new,
);

/// Unduh / hapus paket peta satelit offline per gunung.
class PaketSatelitNotifier extends Notifier<Map<String, PaketSatelit>> {
  final _sibuk = <String>{};

  SatelitOfflineService get _layanan => ref.read(satelitOfflineServiceProvider);

  @override
  Map<String, PaketSatelit> build() {
    Future.microtask(muatUlang);
    return const {};
  }

  /// Baca ulang daftar paket tersimpan di perangkat.
  Future<void> muatUlang() async {
    Map<String, int> ada;
    try {
      ada = await _layanan.daftar();
    } catch (_) {
      return;
    }
    if (!ref.mounted) return;
    state = {
      for (final MapEntry(:key, :value) in state.entries)
        if (_sibuk.contains(key)) key: value,
      for (final MapEntry(:key, :value) in ada.entries)
        if (!_sibuk.contains(key)) key: PaketSatelit(progres: 1, bytes: value),
    };
  }

  /// Mengunduh paket satelit; mengembalikan pesan galat bila gagal.
  Future<String?> unduh(Gunung g) async {
    if (!_layanan.didukung) return 'Peta satelit offline belum aktif di versi ini.';
    if (!_sibuk.add(g.id)) return 'Paket satelit ini sedang diproses.';
    state = {...state, g.id: const PaketSatelit(mengunduh: true)};
    try {
      await for (final p in _layanan.unduh(g)) {
        if (!ref.mounted) return 'Unduhan terhenti.';
        state = {...state, g.id: PaketSatelit(progres: p.progres, bytes: p.bytes, mengunduh: true)};
      }
      final bytes = (await _layanan.daftar())[g.id];
      if (bytes == null) throw StateError('Paket belum terkonfirmasi tersimpan.');
      if (!ref.mounted) return 'Unduhan terhenti.';
      state = {...state, g.id: PaketSatelit(progres: 1, bytes: bytes)};
      return null;
    } catch (e) {
      if (ref.mounted) state = {...state}..remove(g.id);
      if (e is UnduhanDibatalkan || _dibatalkan.remove(g.id)) return 'Unduhan peta satelit dibatalkan.';
      return 'Gagal mengunduh atau memeriksa paket satelit. ($e)';
    } finally {
      _sibuk.remove(g.id);
    }
  }

  final _dibatalkan = <String>{};

  /// Batalkan unduhan yang sedang berjalan (data setengah jadi ikut dihapus).
  Future<void> batalkan(String gunungId) async {
    if (!(state[gunungId]?.mengunduh ?? false)) return;
    _dibatalkan.add(gunungId);
    await _layanan.batal(gunungId);
  }

  Future<String?> hapus(String gunungId) async {
    if (!_sibuk.add(gunungId)) return 'Tunggu proses paket satelit selesai.';
    try {
      if (_layanan.didukung && (await _layanan.daftar()).containsKey(gunungId)) {
        await _layanan.hapus(gunungId);
      }
      state = {...state}..remove(gunungId);
      return null;
    } catch (e) {
      return 'Gagal menghapus paket satelit. ($e)';
    } finally {
      _sibuk.remove(gunungId);
    }
  }
}
