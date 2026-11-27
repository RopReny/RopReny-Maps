import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/router/routes.dart';
import 'package:ropreny_maps/data/models/gunung.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/features/peta/map/peta_offline_service.dart';
import 'package:ropreny_maps/features/peta/map/satelit_offline.dart';
import 'package:ropreny_maps/features/peta/peta_state.dart';

import 'helpers/test_app.dart';

/// Layanan satelit tiruan: unduhan berjalan dalam 3 langkah, disimpan di memori.
class _SatelitTiruan implements SatelitOfflineService {
  final tersimpan = <String, int>{};
  final dihapus = <String>[];

  @override
  bool get didukung => true;

  @override
  Future<Map<String, int>> daftar() async => {...tersimpan};

  @override
  Stream<ProgresUnduh> unduh(Gunung g) async* {
    for (final p in [0.05, 0.5, 1.0]) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      yield ProgresUnduh(p, (p * 40 * 1024 * 1024).round());
    }
    tersimpan[g.id] = 40 * 1024 * 1024;
  }

  @override
  Future<void> hapus(String gunungId) async {
    dihapus.add(gunungId);
    tersimpan.remove(gunungId);
  }
}

void main() {
  setUpAll(loadAppFonts);

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first
      ..physicalSize = const Size(412, 915) * 2.625
      ..devicePixelRatio = 2.625;
  });

  testWidgets('Paket satelit: unduh → tersimpan (ukuran asli) → hapus', (tester) async {
    final tiruan = _SatelitTiruan();
    final app = await pumpApp(tester, tambahan: [satelitOfflineServiceProvider.overrideWithValue(tiruan)]);
    final gunung = app.container.read(gunungProvider('bawakaraeng'))!;
    final n = app.container.read(paketSatelitProvider.notifier);

    final galat = await tester.runAsync(() => n.unduh(gunung));
    expect(galat, isNull);
    final p = app.container.read(paketSatelitProvider)['bawakaraeng']!;
    expect(p.siap, isTrue);
    expect(p.mb, 40);

    // Dibaca ulang dari perangkat (mis. setelah aplikasi dibuka lagi).
    await tester.runAsync(n.muatUlang);
    expect(app.container.read(paketSatelitProvider)['bawakaraeng']!.siap, isTrue);

    await tester.runAsync(() => n.hapus('bawakaraeng'));
    expect(app.container.read(paketSatelitProvider), isNot(contains('bawakaraeng')));
    expect(tiruan.dihapus, ['bawakaraeng']);
  });

  testWidgets('Jenis peta: Standar, Satelit & 3D terpisah', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    await tapSetelahScroll(tester, find.byTooltip('Jenis peta'));
    await tester.pumpAndSettle();
    expect(find.text('Peta Standar (Topografi)'), findsOneWidget);
    expect(find.text('Satelit'), findsOneWidget);
    expect(find.text('3D'), findsOneWidget);
    expect(JenisPeta.tigaDimensi.pakaiSatelit, isTrue);
    expect(JenisPeta.topografi.pakaiSatelit, isFalse);
    // Pilihan jenis peta diingat antar sesi.
    app.container.read(lapisanPetaProvider.notifier).terapkan(const LapisanPeta(jenis: JenisPeta.tigaDimensi));
    expect(app.container.read(sharedPreferencesProvider).getString('peta.jenis'), 'tigaDimensi');
  });
}
