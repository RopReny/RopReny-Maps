import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/router/routes.dart';
import 'package:ropreny_maps/data/models/gunung.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/features/gunung/screens/detail_gunung_screen.dart';
import 'package:ropreny_maps/features/gunung/screens/pilih_gunung_screen.dart';
import 'package:ropreny_maps/features/jalur/rencana_state.dart';
import 'package:ropreny_maps/features/navigasi/navigasi_provider.dart';
import 'package:ropreny_maps/features/navigasi/rekaman_notifier.dart';

import 'helpers/test_app.dart';

void main() {
  setUpAll(loadAppFonts);

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first
      ..physicalSize = const Size(412, 915) * 2.625
      ..devicePixelRatio = 2.625;
  });

  Future<void> bukaGantiPeta(WidgetTester tester) async {
    await tester.tap(find.text('Peta Navigasi'));
    await tester.pumpAndSettle();
    expect(find.text('Ganti Peta'), findsOneWidget);
  }

  testWidgets('Kartu Peta memuat nama jalur Lingkar Ramma pada layar sempit', (tester) async {
    tester.view.physicalSize = const Size(360, 915) * tester.view.devicePixelRatio;
    addTearDown(tester.view.resetPhysicalSize);
    final app = await pumpApp(tester, lokasi: Routes.peta);
    app.container.read(rencanaProvider.notifier).atur(
      const RencanaPendakian(gunungId: 'lembah-ramma', naikId: 'ramma-lingkar', turunId: 'ramma-lingkar'),
    );
    await tester.pumpAndSettle();
    final detail = find.text('Detail Rute');
    await tester.ensureVisible(detail);
    final nama = tester.getRect(find.text('C · Lingkar Talung – Danau Slank'));
    final status = tester.getRect(find.text('Segmen Aktif'));
    expect(status.top, greaterThanOrEqualTo(nama.bottom));
    expect(nama.right, lessThan(tester.getRect(detail).left));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ketuk judul Peta → ganti ke jalur lain di gunung yang sama', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    await bukaGantiPeta(tester);
    expect(find.text('Gunung Bawakaraeng'), findsWidgets);
    expect(find.text('Jalur Lembanna (A)'), findsOneWidget); // yang sedang dipakai

    await tester.tap(find.text('Jalur Tassoso'));
    await tester.pumpAndSettle();
    expect(find.text('Ganti Peta'), findsNothing);
    expect(app.container.read(rencanaProvider)!.naikId, 'tassoso');
    expect(app.container.read(jalurAktifProvider)!.jalur.nama, 'Tassoso');
    expect(find.text('Peta beralih ke Jalur Tassoso.'), findsOneWidget);
  });

  testWidgets('Ganti ke gunung lain → Detail Gunung untuk memilih jalurnya', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    // Paket Rinjani sudah diunduh → muncul sebagai pilihan cepat.
    app.container.read(daftarGunungProvider.notifier).state = [
      for (final g in app.container.read(daftarGunungProvider))
        g.id == 'rinjani' ? g.copyWith(status: StatusPaket.diunduh) : g,
    ];
    await bukaGantiPeta(tester);
    await tester.tap(find.text('Gunung Rinjani'));
    await tester.pumpAndSettle();
    expect(find.byType(DetailGunungScreen), findsOneWidget);
    expect(
      app.container.read(rencanaProvider)!.gunungId,
      'bawakaraeng',
      reason: 'belum berganti sebelum memilih jalur',
    );
  });

  testWidgets('Lihat Semua Gunung → Pilih Gunung', (tester) async {
    await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    await bukaGantiPeta(tester);
    await tester.tap(find.text('Lihat Semua Gunung'));
    await tester.pumpAndSettle();
    expect(find.byType(PilihGunungScreen), findsOneWidget);
  });

  testWidgets('Saat merekam, peta tidak bisa diganti', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => app.container
          .read(rekamanProvider.notifier)
          .mulai(gunungId: 'bawakaraeng', jalurNaikId: 'lembanna', jalurTurunId: 'lembanna'),
    );
    await tester.pumpAndSettle();
    await bukaGantiPeta(tester);
    expect(find.textContaining('Selesaikan rekaman dulu'), findsOneWidget);
    await tester.tap(find.text('Jalur Tassoso'));
    await tester.pumpAndSettle();
    expect(app.container.read(rencanaProvider)!.naikId, 'lembanna');
  });

  testWidgets('Pilih Latimojong (belum ada jalur) → tab Jalur & Peta ikut Latimojong, bukan Bawakaraeng', (
    tester,
  ) async {
    final app = await pumpApp(tester, lokasi: Routes.detailGunung('latimojong'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(app.container.read(gunungDiPetaProvider), 'latimojong');
    expect(app.container.read(jalurAktifProvider), isNull, reason: 'jalur Bawakaraeng tidak dipakai di Latimojong');

    app.router.go(Routes.jalur);
    await tester.pumpAndSettle();
    expect(find.text('Gunung Latimojong'), findsOneWidget);
    expect(find.textContaining('Lembanna'), findsNothing);
    expect(find.text('Tambah Jalur Sendiri'), findsOneWidget);

    app.router.go(Routes.peta);
    await tester.pumpAndSettle();
    expect(find.textContaining('Gunung Latimojong belum punya jalur'), findsOneWidget);
    // Hanya melihat-lihat → kembali ke rencana semula.
    await tester.tap(find.text('Kembali ke Jalur Lembanna'));
    await tester.pumpAndSettle();
    expect(app.container.read(gunungDiPetaProvider), 'bawakaraeng');
    expect(app.container.read(jalurAktifProvider)!.jalur.nama, 'Lembanna');
  });

  testWidgets('Membuka gunung lain saat merekam tidak mengganti peta', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => app.container
          .read(rekamanProvider.notifier)
          .mulai(gunungId: 'bawakaraeng', jalurNaikId: 'lembanna', jalurTurunId: 'lembanna'),
    );
    app.router.go(Routes.detailGunung('latimojong'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(app.container.read(gunungDiPetaProvider), 'bawakaraeng');
  });
}
