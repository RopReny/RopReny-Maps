import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers.dart';
import 'cuaca/cuaca_service.dart';
import 'peta/map/satelit_offline.dart';
import 'jalur/cari_jalur_osm.dart';

/// Muat ulang data halaman (tarik ke bawah): status paket peta offline dan — bila [gunungId] diisi — cuaca
/// serta jalur OpenStreetMap gunung itu. Data dari database (jalur, GPX, titik, riwayat) tidak perlu dimuat
/// ulang: alirannya otomatis memperbarui halaman setiap kali isinya berubah.
Future<void> segarkanData(WidgetRef ref, {String? gunungId}) async {
  final tugas = <Future<void>>[
    ref.read(daftarGunungProvider.notifier).muatUlangStatus(),
    ref.read(paketSatelitProvider.notifier).muatUlang(),
  ];
  if (gunungId != null) {
    tugas.add(ref.read(cuacaProvider(gunungId).notifier).perbarui(diam: true).then((_) {}));
    // Jalur OSM hanya ditawarkan untuk gunung tanpa jalur (kartunya memantau provider ini).
    if (ref.read(gunungProvider(gunungId))?.adaDataJalur == false) ref.invalidate(jalurOsmProvider(gunungId));
  }
  // Gagal/offline/lambat tidak boleh membuat animasi memuat berputar selamanya.
  await Future.wait(
    tugas,
  ).timeout(const Duration(seconds: 15), onTimeout: () => const []).catchError((_) => const <void>[]);
}
