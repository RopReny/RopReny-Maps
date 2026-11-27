import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/gpx/berkas_jalur.dart';
import 'package:ropreny_maps/core/router/routes.dart';
import 'package:ropreny_maps/core/widgets/tarik_segarkan.dart';
import 'package:ropreny_maps/data/jalur_pengguna.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/features/jalur/rencana_state.dart';
import 'package:ropreny_maps/features/jalur/tambah_jalur.dart';
import 'package:ropreny_maps/features/navigasi/navigasi_provider.dart';

import 'helpers/test_app.dart';

/// GPX survei 3 titik di sekitar Jalur Lembanna.
const _gpxSurvei = '''<gpx version="1.1"><trk><name>Survei Lembanna</name><trkseg>
<trkpt lat="-5.261" lon="119.9205"/><trkpt lat="-5.28" lon="119.93"/><trkpt lat="-5.30" lon="119.94"/>
</trkseg></trk></gpx>''';

void main() {
  setUpAll(loadAppFonts);

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first
      ..physicalSize = const Size(412, 915) * 2.625
      ..devicePixelRatio = 2.625;
  });

  Future<void> tarikKeBawah(WidgetTester tester) async {
    await tester.fling(find.byType(Scrollable).first, const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(RefreshProgressIndicator), findsOneWidget, reason: 'animasi memuat tampil');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
    await tester.pump(TarikSegarkan.lamaMinimum);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // Setelah memuat: halaman muncul memantul dari tengah (masih lebih kecil dari ukuran asli).
    final skala = tester
        .widget<ScaleTransition>(
          find.descendant(of: find.byType(TarikSegarkan).first, matching: find.byType(ScaleTransition)).first,
        )
        .scale
        .value;
    expect(skala, lessThan(1.0), reason: 'animasi muncul berjalan');
    await tester.pumpAndSettle();
    expect(find.byType(RefreshProgressIndicator), findsNothing);
    expect(
      tester
          .widget<ScaleTransition>(
            find.descendant(of: find.byType(TarikSegarkan).first, matching: find.byType(ScaleTransition)).first,
          )
          .scale
          .value,
      1.0,
    );
  }

  testWidgets('Tarik ke bawah di tab Jalur, Pilih Gunung, Detail Gunung & Peta → animasi memuat lalu selesai', (
    tester,
  ) async {
    final app = await pumpApp(tester, lokasi: Routes.pilihGunung);
    await tester.pumpAndSettle();
    await tarikKeBawah(tester);
    for (final r in [Routes.jalur, Routes.detailGunung('bawakaraeng'), Routes.peta]) {
      app.router.go(r);
      await tester.pumpAndSettle();
      await tarikKeBawah(tester);
    }
  });

  testWidgets('Jalur bawaan: impor GPX lalu Hapus GPX → kembali ke garis perkiraan', (tester) async {
    final app = await pumpApp(
      tester,
      lokasi: Routes.jalur,
      tambahan: [pemilihBerkasProvider.overrideWithValue(() async => (nama: 'survei.gpx', isi: _gpxSurvei))],
    );
    await tester.pumpAndSettle();
    expect(find.text('Hapus GPX'), findsNothing, reason: 'belum ada GPX yang bisa dihapus');
    await tapSetelahScroll(tester, find.text('Impor GPX'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(app.container.read(jalurAktifProvider)!.jalur.terverifikasi, isTrue);

    await tapSetelahScroll(tester, find.text('Hapus GPX'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(app.container.read(jalurAktifProvider)!.jalur.terverifikasi, isFalse);
    expect(find.text('Hapus GPX'), findsNothing);
    expect(find.text('Garis jalur masih perkiraan'), findsOneWidget);
  });

  testWidgets('Jalur buatan (GPX) di tab Jalur: "Hapus Jalur" benar-benar menghapus', (tester) async {
    final app = await pumpApp(tester, jalurDipilih: false);
    final gunung = app.container.read(gunungProvider('merbabu'))!;
    final b = BacaBerkasJalur.baca(
      '<gpx><trk><trkseg>${[for (var i = 0; i <= 20; i++) '<trkpt lat="${-7.48424 + i * 0.0015}" lon="110.43969"><ele>${2200 + i * 40}</ele></trkpt>'].join()}</trkseg></trk></gpx>',
    );
    final id = await tester.runAsync(
      () => app.db.simpanJalurPengguna(
        DrafJalur.dari(
          titik: b.titik,
          gunung: gunung,
        ).keCompanion(gunungId: 'merbabu', nama: 'Selo', sumber: 'berkas selo.gpx'),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    app.container
        .read(rencanaProvider.notifier)
        .atur(RencanaPendakian(gunungId: 'merbabu', naikId: 'u$id', turunId: 'u$id'));
    app.router.go(Routes.jalur);
    await tester.pumpAndSettle();
    expect(find.text('Hapus GPX'), findsNothing, reason: 'tombol lama yang tidak menghapus apa-apa');

    await tapSetelahScroll(tester, find.text('Hapus Jalur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    expect(app.container.read(jalurGunungProvider('merbabu')), isEmpty);
    expect(app.container.read(rencanaProvider), isNull);
    expect(
      app.container.read(gunungDiPetaProvider),
      'merbabu',
      reason: 'tetap di Merbabu, bukan kembali ke Bawakaraeng',
    );
    expect(find.text('Gunung Merbabu (3.145 mdpl)'), findsOneWidget);
    expect(find.text('Tambah Jalur Sendiri'), findsOneWidget);
  });
}
