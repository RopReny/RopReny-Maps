import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Peta lama (MapLibre + tile OpenFreeMap/OpenStreetMap) sudah diganti Mapbox. Paket offline & cache
/// lamanya tersimpan di berkas `mbgl-offline.db*` dan tidak terbaca lagi, jadi dihapus sekali saat
/// aplikasi dibuka agar tidak memakan memori. Pengguna perlu mengunduh ulang peta Standar yang baru.
const _kunciSelesai = 'migrasi.petaLamaDihapus';

/// Mengembalikan jumlah byte yang dibebaskan (0 bila sudah pernah dijalankan / tidak ada).
Future<int> hapusPetaLama(SharedPreferences prefs) async {
  if (kIsWeb || prefs.getBool(_kunciSelesai) == true) return 0;
  var dibebaskan = 0;
  try {
    // MapLibre Android menyimpan basis datanya di folder `files` aplikasi (= Application Support).
    final folder = [await getApplicationSupportDirectory(), await getApplicationCacheDirectory()];
    for (final d in folder) {
      if (!d.existsSync()) continue;
      for (final f in d.listSync(followLinks: false).whereType<File>()) {
        final nama = f.uri.pathSegments.last;
        if (nama.startsWith('mbgl-offline.db')) {
          dibebaskan += f.lengthSync();
          f.deleteSync();
        }
      }
    }
  } catch (e) {
    debugPrint('Gagal menghapus peta lama: $e');
  }
  // Ukuran paket lama yang tercatat juga tidak berlaku lagi.
  for (final k in prefs.getKeys().where((k) => k.startsWith('paket.') && k.endsWith('.bytes')).toList()) {
    await prefs.remove(k);
  }
  await prefs.setBool(_kunciSelesai, true);
  return dibebaskan;
}
