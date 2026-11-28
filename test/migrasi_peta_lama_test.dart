import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:ropreny_maps/features/peta/map/migrasi_peta_lama.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Folder aplikasi tiruan di direktori sementara.
class _FolderTiruan extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _FolderTiruan(this.files, this.cache);

  final String files;
  final String cache;

  @override
  Future<String?> getApplicationSupportPath() async => files;

  @override
  Future<String?> getApplicationCachePath() async => cache;
}

void main() {
  late Directory akar;
  late Directory files;
  late Directory cache;

  setUp(() {
    akar = Directory.systemTemp.createTempSync('peta_lama_');
    files = Directory('${akar.path}/files')..createSync();
    cache = Directory('${akar.path}/cache')..createSync();
    PathProviderPlatform.instance = _FolderTiruan(files.path, cache.path);
  });

  tearDown(() => akar.deleteSync(recursive: true));

  testWidgets('Peta lama MapLibre dihapus sekali; data Mapbox & berkas lain tetap aman', (tester) async {
    SharedPreferences.setMockInitialValues({'paket.bawakaraeng.bytes': 7 << 20, 'pengaturan.format': 1});
    final prefs = await SharedPreferences.getInstance();

    await tester.runAsync(() async {
      // Berkas peta lama (basis data MapLibre + jurnalnya) & berkas yang harus tetap ada.
      File('${files.path}/mbgl-offline.db').writeAsBytesSync(List.filled(3000, 1));
      File('${files.path}/mbgl-offline.db-journal').writeAsBytesSync(List.filled(500, 1));
      File('${cache.path}/mbgl-offline.db-wal').writeAsBytesSync(List.filled(200, 1));
      Directory('${files.path}/.mapbox/map_data').createSync(recursive: true);
      File('${files.path}/.mapbox/map_data/map_data.db').writeAsBytesSync(List.filled(100, 1));
      File('${files.path}/catatan.txt').writeAsStringSync('jangan dihapus');

      expect(hasilHapusPetaLama(prefs), isNull, reason: 'belum pernah dijalankan');
      final dibebaskan = await hapusPetaLama(prefs);
      expect(dibebaskan, 3700);
      expect(File('${files.path}/mbgl-offline.db').existsSync(), isFalse);
      expect(File('${files.path}/mbgl-offline.db-journal').existsSync(), isFalse);
      expect(File('${cache.path}/mbgl-offline.db-wal').existsSync(), isFalse);
      // Paket Mapbox baru & berkas lain tidak tersentuh.
      expect(File('${files.path}/.mapbox/map_data/map_data.db').existsSync(), isTrue);
      expect(File('${files.path}/catatan.txt').existsSync(), isTrue);
      // Catatan ukuran paket lama ikut dibuang, pengaturan lain tetap.
      expect(prefs.getInt('paket.bawakaraeng.bytes'), isNull);
      expect(prefs.getInt('pengaturan.format'), 1);
      expect(hasilHapusPetaLama(prefs), 3700);

      // Hanya sekali: berkas bernama sama yang muncul belakangan tidak disentuh lagi.
      File('${files.path}/mbgl-offline.db').writeAsBytesSync([1]);
      expect(await hapusPetaLama(prefs), 0);
      expect(File('${files.path}/mbgl-offline.db').existsSync(), isTrue);
    });
  });
}
