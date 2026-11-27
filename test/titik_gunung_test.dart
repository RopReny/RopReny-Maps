import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/geo/geo.dart';
import 'package:ropreny_maps/core/router/routes.dart';
import 'package:ropreny_maps/data/db/database.dart';
import 'package:ropreny_maps/features/peta/peta_state.dart';

import 'helpers/fakes.dart';
import 'helpers/test_app.dart';

void main() {
  setUpAll(loadAppFonts);

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first
      ..physicalSize = const Size(412, 915) * 2.625
      ..devicePixelRatio = 2.625;
  });

  Future<void> bukaTandai(WidgetTester tester) async {
    await tapSetelahScroll(tester, find.byTooltip('Tandai titik'));
    await tester.pumpAndSettle();
  }

  testWidgets('Titik tersimpan di gunung yang dipilih, tidak tampil di gunung lain', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    await bukaTandai(tester);
    expect(find.text('0 titik tersimpan di Gunung Bawakaraeng'), findsOneWidget);
    await tester.tap(find.text('Sumber Air'));
    await tester.pump();
    await tester.tap(find.text('Simpan Titik'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    final semua = await tester.runAsync(() => app.db.semuaWaypoint().first);
    expect(semua!.single.gunungId, 'bawakaraeng');
    expect(app.container.read(titikGunungProvider('bawakaraeng')), hasLength(1));
    expect(app.container.read(titikGunungProvider('latimojong')), isEmpty);

    // Pindah ke Latimojong: titik Bawakaraeng tidak tampil di pilihan tujuan.
    app.router.go(Routes.detailGunung('latimojong'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    app.router.go(Routes.peta);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await bukaTandai(tester);
    expect(find.text('0 titik tersimpan di Gunung Latimojong'), findsOneWidget);
  });

  testWidgets('Titik versi lama (tanpa gunung) hanya tampil di gunung terdekat (≤ 20 km)', (tester) async {
    final app = await pumpApp(tester);
    final sub = app.container.listen(waypointDbProvider, (_, _) {});
    addTearDown(sub.close);
    await tester.runAsync(
      () => app.db.simpanWaypoint(
        WaypointsCompanion.insert(
          nama: 'Mata air lama',
          kategori: 'sumberAir',
          lat: posisiUji.lat,
          lon: posisiUji.lon,
          dibuat: DateTime(2026, 1, 1),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    expect(app.container.read(titikGunungProvider('bawakaraeng')).single.nama, 'Mata air lama');
    expect(app.container.read(titikGunungProvider('latimojong')), isEmpty);
  });

  testWidgets('Hapus titik dari daftar (bisa diurungkan), lalu tandai ulang', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.peta);
    await tester.runAsync(() async {
      for (final nama in ['Pos 1', 'Pos 2']) {
        await app.db.simpanWaypoint(
          WaypointsCompanion.insert(
            gunungId: const Value('bawakaraeng'),
            nama: nama,
            kategori: 'pos',
            lat: posisiUji.lat,
            lon: posisiUji.lon,
            dibuat: DateTime.now(),
          ),
        );
      }
    });
    await tester.pumpAndSettle();
    await bukaTandai(tester);
    await tester.tap(find.text('2 titik tersimpan di Gunung Bawakaraeng'));
    await tester.pumpAndSettle();
    expect(find.text('Titik Tersimpan'), findsOneWidget);

    // Hapus lalu urungkan.
    await tester.tap(find.byTooltip('Hapus Pos 2'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(app.container.read(titikGunungProvider('bawakaraeng')).map((w) => w.nama), ['Pos 1']);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(app.container.read(titikGunungProvider('bawakaraeng')), hasLength(2));

    // Hapus permanen.
    await tester.tap(find.byTooltip('Hapus Pos 1'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(app.container.read(titikGunungProvider('bawakaraeng')).map((w) => w.nama), ['Pos 2']);
  });

  Future<void> simpanTitik(AppUji app, WidgetTester tester, String gunungId, String nama, String kategori, LatLon p) =>
      tester
          .runAsync(
            () => app.db.simpanWaypoint(
              WaypointsCompanion.insert(
                gunungId: Value(gunungId),
                nama: nama,
                kategori: kategori,
                lat: p.lat,
                lon: p.lon,
                dibuat: DateTime.now(),
              ),
            ),
          )
          .then((_) {});

  testWidgets('Titik tandaan muncul di urutan pos tab Jalur sesuai letaknya; yang jauh diringkas', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.jalur);
    await simpanTitik(app, tester, 'bawakaraeng', 'Mata air kecil', 'sumberAir', posisiUji);
    await simpanTitik(app, tester, 'bawakaraeng', 'Air terjun', 'foto', const LatLon(-5.25, 119.97));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Mata air kecil'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Tandaanmu'), findsOneWidget);
    expect(find.textContaining('Sumber Air · Setelah Pos'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('1 titik tandaanmu lebih dari 500 m'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('(Air terjun)'), findsOneWidget);
    expect(find.text('Jadikan pos'), findsNothing, reason: 'jalur bawaan tidak bisa diubah');
  });

  testWidgets('Gunung tanpa jalur: titik tandaan tetap tampil di tab Jalur', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.detailGunung('latimojong'));
    await simpanTitik(app, tester, 'latimojong', 'Pos 1', 'pos', const LatLon(-3.40, 120.03));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    app.router.go(Routes.jalur);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Titik yang kamu tandai (1)'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pos 1'), findsOneWidget);
  });
}
