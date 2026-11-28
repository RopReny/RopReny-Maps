import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ropreny_maps/app.dart';
import 'package:ropreny_maps/core/router/app_router.dart';
import 'package:ropreny_maps/data/db/database.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/core/widgets/splash_logo.dart';
import 'package:ropreny_maps/features/darurat/sinyal_sos.dart';
import 'package:ropreny_maps/features/navigasi/baterai_provider.dart';
import 'package:ropreny_maps/features/cuaca/cuaca_service.dart';
import 'package:ropreny_maps/features/navigasi/sensor_providers.dart';
import 'package:ropreny_maps/features/peta/map/peta_jalur_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// Memuat semua font dari FontManifest agar teks & ikon tampil asli di test.
Future<void> loadAppFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

class AppUji {
  AppUji(this.container, this.lokasi, this.db);

  final ProviderContainer container;
  final FakeLokasiService lokasi;
  final AppDatabase db;

  GoRouter get router => container.read(appRouterProvider);
}

/// Memasang aplikasi lengkap dengan sensor, peta, unduhan, cuaca, dan database tiruan.
/// [jalurDipilih]: rencana Jalur Lembanna sudah dipilih (default), seperti pendaki yang sudah
/// memilih jalur. Set `false` untuk menguji keadaan sebelum memilih jalur.
Future<AppUji> pumpApp(
  WidgetTester tester, {
  bool onboardingSelesai = true,
  String? lokasi,
  bool jalurDipilih = true,
  List<String> paketAwal = const ['bawakaraeng', 'lembah-ramma', 'merbabu', 'latimojong', 'klabat', 'rinjani'],
  FakeAlatSinyal? alatSinyal,
  List<Override> tambahan = const [],
}) async {
  SharedPreferences.setMockInitialValues({
    'onboarding_selesai': onboardingSelesai,
    if (jalurDipilih) 'rencana': ['bawakaraeng', 'lembanna', 'lembanna'],
  });
  final prefs = await SharedPreferences.getInstance();
  final gps = FakeLokasiService();
  final db = databaseUji();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      lokasiServiceProvider.overrideWithValue(gps),
      kompasServiceProvider.overrideWithValue(FakeKompasService()),
      barometerServiceProvider.overrideWithValue(FakeBarometerService()),
      petaOfflineServiceProvider.overrideWithValue(FakeOfflineService(paketAwal)),
      httpClientProvider.overrideWithValue(httpUji()),
      intervalCuacaProvider.overrideWithValue(null),
      tampilkanSplashProvider.overrideWithValue(false),
      bateraiServiceProvider.overrideWithValue(FakeBateraiService()),
      alatSinyalProvider.overrideWithValue(alatSinyal ?? FakeAlatSinyal()),
      ...tambahan,
      petaBuilderProvider.overrideWithValue(petaUji),
    ],
  );
  addTearDown(() async {
    container.dispose();
    await db.close();
  });
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const RopRenyMapsApp()));
  await tester.pump();
  if (lokasi != null) {
    container.read(appRouterProvider).go(lokasi);
    await tester.pump();
  }
  return AppUji(container, gps, db);
}

/// Menggulir daftar utama sampai [target] terlihat (ke bawah, lalu ke atas bila tak ketemu), lalu mengetuknya.
Future<void> tapSetelahScroll(WidgetTester tester, Finder target) async {
  final daftar = find.byType(Scrollable).first;
  try {
    await tester.scrollUntilVisible(target, 300, scrollable: daftar, maxScrolls: 40);
  } on StateError {
    await tester.scrollUntilVisible(target, -300, scrollable: daftar, maxScrolls: 40);
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
}
