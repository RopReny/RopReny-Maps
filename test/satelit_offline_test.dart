import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/router/routes.dart';
import 'package:ropreny_maps/data/katalog/katalog.dart';
import 'package:ropreny_maps/data/models/gunung.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/features/peta/map/mapbox_offline.dart';
import 'package:ropreny_maps/features/peta/map/peta_offline_service.dart';
import 'package:ropreny_maps/features/peta/map/satelit_offline.dart';
import 'package:ropreny_maps/features/peta/peta_state.dart';

import 'helpers/test_app.dart';

/// Layanan satelit tiruan: unduhan berjalan dalam 3 langkah, disimpan di memori.
/// Bila [tahan] diisi, unduhan berhenti di 50% sampai dibatalkan.
class _SatelitTiruan implements SatelitOfflineService {
  final tersimpan = <String, int>{};
  final dihapus = <String>[];
  final dibatalkan = <String>[];
  bool gagalBaca = false;
  Completer<void>? tahan;

  @override
  bool get didukung => true;

  @override
  Future<Map<String, int>> daftar() async {
    if (gagalBaca) throw StateError('gagal membaca region');
    return {...tersimpan};
  }

  @override
  Stream<ProgresUnduh> unduh(Gunung g) async* {
    for (final p in [0.05, 0.5, 1.0]) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      if (p == 1.0 && tahan != null) {
        await tahan!.future;
        if (dibatalkan.contains(g.id)) throw const UnduhanDibatalkan();
      }
      yield ProgresUnduh(p, (p * 40 * 1024 * 1024).round());
    }
    tersimpan[g.id] = 40 * 1024 * 1024;
  }

  @override
  Future<void> batal(String gunungId) async {
    dibatalkan.add(gunungId);
    tahan?.complete();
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

  test('Paket satelit: unduhan bisa dibatalkan di tengah jalan', () async {
    final tiruan = _SatelitTiruan()..tahan = Completer<void>();
    final c = ProviderContainer(overrides: [satelitOfflineServiceProvider.overrideWithValue(tiruan)]);
    addTearDown(c.dispose);
    final n = c.read(paketSatelitProvider.notifier);
    final gunung = Katalog.gunung.firstWhere((g) => g.id == 'bawakaraeng');

    final unduhan = n.unduh(gunung);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(c.read(paketSatelitProvider)['bawakaraeng']!.mengunduh, isTrue);
    // Hapus ditolak selama mengunduh; pembatalan lewat tombol Batalkan.
    expect(await n.hapus('bawakaraeng'), isNotNull);
    await n.batalkan('bawakaraeng');
    expect(await unduhan.timeout(const Duration(seconds: 5)), 'Unduhan peta satelit dibatalkan.');
    expect(tiruan.dibatalkan, ['bawakaraeng']);
    expect(tiruan.tersimpan, isEmpty);
    expect(c.read(paketSatelitProvider), isNot(contains('bawakaraeng')));
  });

  testWidgets('Satelit: galat verifikasi menggagalkan unduhan dan galat refresh menjaga paket siap', (tester) async {
    final tiruan = _SatelitTiruan();
    final app = await pumpApp(tester, tambahan: [satelitOfflineServiceProvider.overrideWithValue(tiruan)]);
    final gunung = app.container.read(gunungProvider('bawakaraeng'))!;
    final n = app.container.read(paketSatelitProvider.notifier);
    tiruan.gagalBaca = true;
    expect(await tester.runAsync(() => n.unduh(gunung)), isNotNull);
    expect(app.container.read(paketSatelitProvider)[gunung.id], isNull);
    tiruan.gagalBaca = false;
    await tester.runAsync(n.muatUlang);
    tiruan.gagalBaca = true;
    await tester.runAsync(n.muatUlang);
    expect(app.container.read(paketSatelitProvider)[gunung.id]?.siap, isTrue);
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
