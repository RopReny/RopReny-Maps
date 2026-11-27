import 'dart:async';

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
  final _langganan = <String, StreamSubscription<ProgresUnduh>>{};

  SatelitOfflineService get _layanan => ref.read(satelitOfflineServiceProvider);

  @override
  Map<String, PaketSatelit> build() {
    ref.onDispose(() {
      for (final s in _langganan.values) {
        s.cancel();
      }
    });
    Future.microtask(muatUlang);
    return const {};
  }

  /// Baca ulang daftar paket tersimpan di perangkat.
  Future<void> muatUlang() async {
    Map<String, int> ada;
    try {
      ada = await _layanan.daftar();
    } catch (_) {
      ada = {};
    }
    state = {
      for (final MapEntry(:key, :value) in state.entries)
        if (value.mengunduh) key: value,
      for (final MapEntry(:key, :value) in ada.entries)
        if (!(state[key]?.mengunduh ?? false)) key: PaketSatelit(progres: 1, bytes: value),
    };
  }

  /// Mengunduh paket satelit; mengembalikan pesan galat bila gagal.
  Future<String?> unduh(Gunung g) async {
    if (!_layanan.didukung) return 'Peta satelit offline belum aktif di versi ini.';
    if (state[g.id]?.mengunduh ?? false) return null;
    state = {...state, g.id: const PaketSatelit(mengunduh: true)};
    final selesai = Completer<String?>();
    _langganan[g.id] = _layanan
        .unduh(g)
        .listen(
          (p) => state = {...state, g.id: PaketSatelit(progres: p.progres, bytes: p.bytes, mengunduh: p.progres < 1)},
          onError: (Object e) {
            state = {...state}..remove(g.id);
            if (!selesai.isCompleted) {
              selesai.complete('Unduhan peta satelit gagal. Pastikan ada koneksi internet. ($e)');
            }
          },
          onDone: () async {
            _langganan.remove(g.id);
            if (selesai.isCompleted) return;
            final p = state[g.id];
            state = {...state, g.id: PaketSatelit(progres: 1, bytes: p?.bytes ?? 0)};
            selesai.complete(null);
          },
        );
    return selesai.future;
  }

  Future<void> hapus(String gunungId) async {
    await _langganan.remove(gunungId)?.cancel();
    try {
      await _layanan.hapus(gunungId);
    } catch (_) {}
    state = {...state}..remove(gunungId);
  }
}
