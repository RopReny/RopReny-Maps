// Merender layar 01–19 ke PNG untuk dibandingkan dengan docs/stitch.
//
// Jalankan: flutter test test/screenshots_test.dart --update-goldens --tags screenshot
// Hasil:    test/goldens/*.png
@Tags(['screenshot'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' show Value;
import 'package:ropreny_maps/core/router/routes.dart';
import 'package:ropreny_maps/data/db/database.dart';
import 'package:ropreny_maps/data/katalog/katalog.dart';
import 'package:ropreny_maps/features/cuaca/cuaca_service.dart';
import 'package:ropreny_maps/features/navigasi/waktu_terang_provider.dart';
import 'package:ropreny_maps/features/persiapan/perlengkapan.dart';

import 'package:ropreny_maps/features/jalur/widgets/gambar_jalur_map.dart';
import 'package:ropreny_maps/features/jalur/cari_jalur_osm.dart';

import 'helpers/fakes.dart';
import 'helpers/test_app.dart';

typedef _Aksi = Future<void> Function(WidgetTester tester, AppUji app);

Future<void> _bukaSheet(WidgetTester tester, String tooltip) async {
  final target = find.byTooltip(tooltip);
  await tester.scrollUntilVisible(target, 300, scrollable: find.byType(Scrollable).first);
  await tester.tap(target);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// Rekaman contoh 6,5 jam di Jalur A untuk layar 17 & 18.
Future<int> _rekamanContoh(WidgetTester tester, AppUji app) async {
  return (await tester.runAsync(() async {
    final db = app.db;
    final mulai = DateTime(2026, 11, 14, 7, 15);
    final id = await db.mulaiTrack(gunungId: 'bawakaraeng', jalurNaikId: 'lembanna', jalurTurunId: 'lembanna');
    final garis = Katalog.jalur.first.geometri;
    final pos = Katalog.jalur.first.pos;
    for (var i = 0; i < garis.length; i++) {
      await db.tambahTitik(
        TitikTracksCompanion.insert(
          trackId: id,
          lat: garis[i].lat,
          lon: garis[i].lon,
          elevasi: Value(pos[i].elevasi.toDouble()),
          akurasi: 5,
          waktu: mulai.add(Duration(minutes: 55 * i)),
        ),
      );
    }
    await db.perbaruiStatistik(id, jarakM: 12400, naikM: 1415, turunM: 80, elevasiMaks: 2830, jedaDetik: 4800);
    await (db.update(db.tracks)..where((t) => t.id.equals(id))).write(
      TracksCompanion(mulai: Value(mulai), selesai: Value(mulai.add(const Duration(hours: 6, minutes: 42)))),
    );
    return id;
  }))!;
}

Future<void> _isiRiwayat(WidgetTester tester, AppUji app) async {
  await _rekamanContoh(tester, app);
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  await tester.pump();
}

Future<void> _bukaRingkasan(WidgetTester tester, AppUji app) async {
  final id = await _rekamanContoh(tester, app);
  app.router.go(Routes.ringkasan('$id'));
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _tungguCuaca(WidgetTester tester, AppUji app) async {
  final galat = await tester.runAsync(() => app.container.read(cuacaProvider('bawakaraeng').notifier).perbarui());
  expect(galat, isNull);
  expect(app.container.read(cuacaProvider('bawakaraeng')).value, isNotNull);
  await tester.pump();
}

Future<void> _isiPerlengkapan(WidgetTester tester, AppUji app) async {
  app.container.read(perlengkapanProvider.notifier).isiTemplat();
  await _tungguCuaca(tester, app);
}

final _layar = <(String, String, {bool selesai, bool penuh, _Aksi? aksi})>[
  ('01_onboarding_1', Routes.onboarding1, selesai: false, penuh: true, aksi: null),
  ('02_onboarding_2', Routes.onboarding2, selesai: false, penuh: true, aksi: null),
  ('03_izin_lokasi', Routes.izinLokasi, selesai: false, penuh: true, aksi: null),
  ('04_pilih_gunung', Routes.pilihGunung, selesai: true, penuh: false, aksi: null),
  ('04b_filter_gunung', Routes.pilihGunung, selesai: true, penuh: true, aksi: (t, _) => _bukaSheet(t, 'Filter')),
  ('05_detail_gunung', '/gunung/bawakaraeng', selesai: true, penuh: false, aksi: null),
  ('05c_gambar_jalur', Routes.gambarJalur('merbabu'), selesai: true, penuh: true, aksi: null),
  (
    '05d_jalur_otomatis_osm',
    Routes.detailGunung('latimojong'),
    selesai: true,
    penuh: false,
    aksi: (t, app) async {
      await t.runAsync(() => app.container.read(jalurOsmProvider('latimojong').future));
      await t.pump();
    },
  ),
  ('06_detail_jalur', '/gunung/bawakaraeng/jalur/lembanna', selesai: true, penuh: false, aksi: null),
  ('07_bandingkan_jalur', '/gunung/bawakaraeng/bandingkan', selesai: true, penuh: false, aksi: null),
  ('08_rencana_pendakian', '/gunung/bawakaraeng/rencana', selesai: true, penuh: false, aksi: null),
  ('09_peta_navigasi', Routes.peta, selesai: true, penuh: false, aksi: _tungguCuaca),
  ('09b_peta_layar_penuh', Routes.petaLayarPenuh, selesai: true, penuh: true, aksi: null),
  (
    '09c_ganti_peta',
    Routes.peta,
    selesai: true,
    penuh: true,
    aksi: (t, _) async {
      await t.tap(find.text('Peta Navigasi'));
      await t.pumpAndSettle();
    },
  ),
  ('10_jenis_peta', Routes.peta, selesai: true, penuh: true, aksi: (t, _) => _bukaSheet(t, 'Jenis peta')),
  ('11_tandai_titik', Routes.peta, selesai: true, penuh: true, aksi: (t, _) => _bukaSheet(t, 'Tandai titik')),
  ('12_peta_peringatan', Routes.petaPeringatan('simulasi'), selesai: true, penuh: false, aksi: null),
  ('13_kompas', Routes.kompas, selesai: true, penuh: false, aksi: null),
  ('14_jalur', Routes.jalur, selesai: true, penuh: false, aksi: null),
  ('15_cuaca', Routes.cuaca, selesai: true, penuh: false, aksi: _tungguCuaca),
  ('16_darurat', Routes.darurat, selesai: true, penuh: false, aksi: null),
  ('17_ringkasan_pendakian', Routes.saya, selesai: true, penuh: false, aksi: _bukaRingkasan),
  ('18_saya', Routes.saya, selesai: true, penuh: false, aksi: _isiRiwayat),
  ('20_perlengkapan', Routes.perlengkapan, selesai: true, penuh: false, aksi: _isiPerlengkapan),
  ('19_pengaturan', Routes.pengaturan, selesai: true, penuh: false, aksi: null),
];

void main() {
  setUpAll(loadAppFonts);

  for (final (nama, lokasi, :selesai, :penuh, :aksi) in _layar) {
    testWidgets(nama, (tester) async {
      // Layar penuh / sheet: ukuran ponsel asli. Lainnya: tinggi besar agar seluruh isi ikut terekam.
      tester.view
        ..physicalSize = Size(412, penuh ? 915 : 2600) * 2
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      jamUji = () => DateTime(2026, 11, 26, 9, 45);
      addTearDown(() => jamUji = DateTime.now);

      final app = (await tester.runAsync(
        () => pumpApp(
          tester,
          onboardingSelesai: selesai,
          lokasi: lokasi,
          paketAwal: switch (lokasi) {
            Routes.pilihGunung || Routes.pengaturan || Routes.saya => [],
            '/gunung/latimojong' => ['latimojong'],
            '/gambar-jalur/merbabu' => ['merbabu'],
            _ => ['bawakaraeng'],
          },
          // Jam & matahari tetap agar teks "Terbenam … lagi" tidak berubah tiap kali test dijalankan.
          tambahan: [
            jamSekarangProvider.overrideWithValue(() => DateTime(2026, 11, 26, 9, 45)),
            gambarPetaBuilderProvider.overrideWithValue((_) => const ColoredBox(color: Color(0xFFE6EBE4))),
            matahariProvider.overrideWithValue((
              terbit: DateTime(2026, 11, 26, 5, 37),
              terbenam: DateTime(2026, 11, 26, 17, 59),
            )),
          ],
        ),
      ))!;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      if (aksi != null) await aksi(tester, app);
      await tester.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          final img = e.widget as Image;
          await precacheImage(img.image, e);
        }
      });
      await tester.pump(const Duration(milliseconds: 500));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$nama.png'));
    });
  }
}
