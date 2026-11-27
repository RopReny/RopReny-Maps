import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/geo/geo.dart';
import 'package:ropreny_maps/core/geo/koordinat.dart';
import 'package:ropreny_maps/core/router/routes.dart';
import 'package:ropreny_maps/core/sensors/sensor_services.dart';
import 'package:ropreny_maps/data/db/database.dart';
import 'package:ropreny_maps/data/katalog/katalog.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/features/navigasi/rekaman_notifier.dart';
import 'package:ropreny_maps/features/navigasi/sensor_providers.dart';
import 'package:ropreny_maps/features/peta/screens/peta_peringatan_screen.dart';
import 'package:ropreny_maps/features/profil/pengaturan_state.dart';

import 'helpers/fakes.dart';
import 'helpers/test_app.dart';

/// Memastikan setiap pengaturan benar-benar berpengaruh, bukan hanya tersimpan.
void main() {
  setUpAll(loadAppFonts);

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first
      ..physicalSize = const Size(412, 915) * 2.625
      ..devicePixelRatio = 2.625;
  });

  test('Label interval sama dengan setelan GPS yang dipakai', () {
    expect(IntervalGps.presisi.label, 'Presisi tinggi · 2 dtk / 1 m');
    expect(IntervalGps.hemat.label, 'Hemat baterai · 5 dtk / 3 m');
    expect(IntervalGps.ultra.label, 'Super hemat · 30 dtk / 15 m');
  });

  testWidgets('Presisi tinggi langsung dipakai GPS & tersimpan walau tanpa menekan Simpan', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.pengaturan);
    await tester.pumpAndSettle();
    expect(app.lokasi.setelanTerakhir?.intervalDetik, 5, reason: 'bawaan: hemat');

    await tester.tap(find.text(IntervalGps.hemat.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(IntervalGps.presisi.label).last);
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();

    expect(app.lokasi.setelanTerakhir?.intervalDetik, 2, reason: 'GPS diminta ulang dengan interval presisi');
    expect(app.lokasi.setelanTerakhir?.jarakMinM, 1);
    expect(app.container.read(sharedPreferencesProvider).getInt('pengaturan.interval'), IntervalGps.presisi.index);
    expect(find.textContaining('Posisi diperbarui paling sering'), findsOneWidget);
    // Status sensor nyata (bukan teks tetap).
    expect(find.textContaining('Kompas:'), findsOneWidget);
    expect(find.textContaining('Ketinggian:'), findsOneWidget);
  });

  Future<AppUji> siapkanJalurGpx(WidgetTester tester) async {
    final app = await pumpApp(tester, lokasi: Routes.peta);
    final garis = Katalog.jalur.first.geometri.map((p) => '${p.lat},${p.lon},').join(';');
    await tester.runAsync(
      () => app.db.simpanJalurImpor(
        JalurImporCompanion.insert(jalurId: 'lembanna', nama: 'Survei', titik: garis, dibuat: DateTime.now()),
      ),
    );
    await tester.pumpAndSettle();
    return app;
  }

  Future<void> jalanMenyimpang(AppUji app, WidgetTester tester, double derajatBujur) async {
    await tapSetelahScroll(tester, find.text('Mulai Rekam'));
    await tester.pumpAndSettle();
    final awal = DateTime.now();
    for (var i = 0; i < 4; i++) {
      app.lokasi.kirim(
        PosisiGps(
          titik: LatLon(posisiUji.lat, posisiUji.lon + (i == 0 ? 0 : derajatBujur)),
          akurasi: 4,
          waktu: awal.add(Duration(minutes: i)),
          elevasi: 2150,
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('Peringatan keluar jalur dimatikan → tidak ada peringatan', (tester) async {
    final app = await siapkanJalurGpx(tester);
    final p = app.container.read(pengaturanProvider);
    await app.container.read(pengaturanProvider.notifier).simpan(p.copyWith(peringatanKeluarJalur: false));
    await jalanMenyimpang(app, tester, 0.001); // ±110 m
    expect(find.byType(PetaPeringatanScreen), findsNothing);
    expect(app.container.read(rekamanProvider).jumlahPeringatan, 0);
  });

  testWidgets('Ambang keluar jalur dipakai: 75 m dari jalur tidak memicu bila ambang 100 m', (tester) async {
    final app = await siapkanJalurGpx(tester);
    final p = app.container.read(pengaturanProvider);
    await app.container.read(pengaturanProvider.notifier).simpan(p.copyWith(ambangKeluarJalurM: 100));
    await jalanMenyimpang(app, tester, 0.00068); // ±75 m
    expect(find.byType(PetaPeringatanScreen), findsNothing);
  });

  testWidgets('Ambang keluar jalur dipakai: 75 m dari jalur memicu bila ambang 50 m', (tester) async {
    final app = await siapkanJalurGpx(tester);
    await jalanMenyimpang(app, tester, 0.00068);
    expect(find.byType(PetaPeringatanScreen), findsOneWidget);
  });

  testWidgets('Format UTM tampil di Darurat & Kompas', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.darurat);
    final p = app.container.read(pengaturanProvider);
    await app.container.read(pengaturanProvider.notifier).simpan(p.copyWith(format: FormatKoordinat.utm));
    await tester.pumpAndSettle();
    expect(find.text('UTM'), findsOneWidget);
    expect(find.text(Geo.utm(posisiUji)), findsOneWidget);
    expect(app.container.read(setelanGpsProvider).intervalDetik, 5);
  });
}
