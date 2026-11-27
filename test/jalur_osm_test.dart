import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/geo/geo.dart';
import 'package:ropreny_maps/core/router/routes.dart';
import 'package:ropreny_maps/data/models/jalur.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/features/jalur/cari_jalur_osm.dart';
import 'package:ropreny_maps/features/jalur/rencana_state.dart';
import 'package:ropreny_maps/features/navigasi/navigasi_provider.dart';

import 'helpers/test_app.dart';

const _puncakLatimojong = LatLon(-3.3836, 120.0223);

/// Data asli OpenStreetMap (Overpass, radius 9 km dari puncak Latimojong). © kontributor OpenStreetMap, ODbL.
Map<String, dynamic> _data() =>
    jsonDecode(File('test/fixtures/overpass_latimojong.json').readAsStringSync()) as Map<String, dynamic>;

void main() {
  setUpAll(loadAppFonts);

  group('Menyusun jalur dari OpenStreetMap', () {
    test('Latimojong: jalur pendakian bernama ditemukan, bawah → puncak', () {
      final hasil = susunJalurOsm(_data(), _puncakLatimojong);
      expect(hasil, isNotEmpty);
      final j = hasil.first;
      expect(j.nama, 'Jalur Pendakian Gunung Latimojong');
      expect(j.panjangM, inInclusiveRange(7000, 12000)); // jalur bernama 8 km + jalan tanah di bawahnya
      expect(Geo.jarak(j.garis.last, _puncakLatimojong), lessThan(500), reason: 'berakhir dekat puncak');
      expect(Geo.jarak(j.garis.first, _puncakLatimojong), greaterThan(3000), reason: 'dimulai jauh di bawah');
      expect(j.garis.length, greaterThan(500), reason: 'mengikuti kelokan, bukan garis lurus');
    });

    test('Tanpa jalan setapak di dekat puncak → tidak ada saran', () {
      expect(susunJalurOsm(_data(), const LatLon(-3.5, 120.3)), isEmpty);
      expect(susunJalurOsm({'elements': <Object>[]}, _puncakLatimojong), isEmpty);
    });
  });

  testWidgets('Pilih Latimojong → jalur otomatis dari OSM → pakai → navigasi menyesuaikan', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.detailGunung('latimojong'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Jalur ditemukan otomatis'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Jalur ditemukan otomatis'), findsOneWidget);
    expect(find.text('Jalur Pendakian Gunung Latimojong'), findsOneWidget);

    await tapSetelahScroll(tester, find.text('Pakai'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(find.text('Periksa Jalur'), findsOneWidget);
    await tester.tap(find.text('Simpan Jalur'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    final jalur = app.container.read(jalurGunungProvider('latimojong')).single;
    expect(jalur.nama, 'Latimojong');
    expect(jalur.sumber, contains('OpenStreetMap'));
    expect(jalur.pos.first.jenis, JenisPos.basecamp);
    expect(jalur.pos.last.jenis, JenisPos.puncak);

    await tester.tap(find.text('Gunakan Jalur Latimojong'));
    await tester.pumpAndSettle();
    expect(app.container.read(rencanaProvider)!.gunungId, 'latimojong');
    final aktif = app.container.read(jalurAktifProvider)!;
    expect(aktif.jalur.gunungId, 'latimojong');
    expect(aktif.garis.length, greaterThan(100));
  });

  testWidgets('Gunung tanpa data OSM: dijelaskan & tetap bisa tambah sendiri', (tester) async {
    await pumpApp(tester, lokasi: Routes.detailGunung('merbabu'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Tidak ada jalur di OpenStreetMap'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tidak ada jalur di OpenStreetMap'), findsOneWidget);
    expect(find.text('Tambah Jalur Sendiri'), findsOneWidget);
  });
}
