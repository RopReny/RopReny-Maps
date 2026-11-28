import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/geo/geo.dart';
import 'package:ropreny_maps/core/geo/matahari.dart';
import 'package:ropreny_maps/core/router/routes.dart';
import 'package:ropreny_maps/core/sensors/baterai_service.dart';
import 'package:ropreny_maps/core/utils/rute_jalan.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/core/sensors/sensor_services.dart';
import 'package:ropreny_maps/features/darurat/sinyal_sos.dart';
import 'package:ropreny_maps/features/navigasi/baterai_provider.dart';
import 'package:ropreny_maps/features/navigasi/rekaman_notifier.dart';
import 'package:ropreny_maps/features/kompas/screens/kompas_screen.dart';
import 'package:ropreny_maps/features/kompas/widgets/compass_dial.dart';
import 'package:ropreny_maps/features/navigasi/tujuan_provider.dart';
import 'package:ropreny_maps/features/navigasi/sensor_providers.dart';
import 'package:ropreny_maps/features/persiapan/perlengkapan.dart';

import 'helpers/fakes.dart';
import 'helpers/test_app.dart';

class _BateraiManual implements BateraiService {
  final ctrl = StreamController<BacaanBaterai>.broadcast();

  @override
  Stream<BacaanBaterai> aliran() => ctrl.stream;
}

void main() {
  setUpAll(loadAppFonts);

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first
      ..physicalSize = const Size(412, 915) * 2.625
      ..devicePixelRatio = 2.625;
  });

  group('Matahari', () {
    test('Terbit & terbenam di Bawakaraeng masuk akal (UTC)', () {
      final m = Matahari.hari(const LatLon(-5.3173, 119.944), DateTime(2026, 11, 26))!;
      // WITA = UTC+8; terbit ±05:35 WITA (21:35 UTC), terbenam ±18:05 WITA (10:05 UTC).
      final terbenam = m.terbenam.toUtc();
      final terbit = m.terbit.toUtc();
      expect(terbenam.hour * 60 + terbenam.minute, inInclusiveRange(9 * 60 + 40, 10 * 60 + 30));
      expect(terbit.hour * 60 + terbit.minute, inInclusiveRange(21 * 60 + 10, 22 * 60));
      expect(m.terbenam.difference(m.terbit).inHours, inInclusiveRange(12, 13));
    });
  });

  group('Mengikuti kelokan jalur', () {
    // Jalur berbentuk L: ke timur ±1,1 km, lalu ke utara ±1,1 km.
    const a = LatLon(-5.0, 120.0), b = LatLon(-5.0, 120.01), c = LatLon(-4.99, 120.01);
    const garis = [a, b, c];

    test('Titik bidik mengikuti tikungan, bukan garis lurus ke tujuan', () {
      final akhir = Geo.panjang(garis);
      // Di awal jalur: bidik ke timur (±90°), padahal tujuan akhir di timur laut (±45°).
      final bidik = Geo.titikBidik(garis, sepanjang: 0, target: akhir, jarakKeGaris: 0);
      expect(Geo.bearing(a, bidik), closeTo(90, 2));
      expect(Geo.bearing(a, c), closeTo(45, 2));
      // Mundur dari ujung: bidik ke selatan.
      final mundur = Geo.titikBidik(garis, sepanjang: akhir, target: 0, jarakKeGaris: 0);
      expect(Geo.bearing(c, mundur), closeTo(180, 2));
      // Jauh dari jalur: bidik titik terdekat pada jalur dulu.
      final balik = Geo.titikBidik(garis, sepanjang: 500, target: akhir, jarakKeGaris: 200);
      expect(Geo.jarak(balik, Geo.titikPada(garis, 500)), lessThan(1));
    });

    test('Potongan garis menyertakan titik belok', () {
      final p = Geo.potong(garis, 100, Geo.panjang(garis) - 100);
      expect(p, contains(b));
      final m = Geo.potong(garis, Geo.panjang(garis) - 100, 100);
      expect(m.first.lat, greaterThan(m.last.lat)); // urutan mundur
    });

    test('Rute jalan raya ke basecamp membuka Google Maps mode berkendara', () {
      final u = uriRuteJalan(const LatLon(-5.261, 119.9205));
      expect(u.host, 'www.google.com');
      expect(u.queryParameters['destination'], '-5.261000,119.920500');
      expect(u.queryParameters['travelmode'], 'driving');
      expect(u.queryParameters.containsKey('origin'), isFalse);
    });

    test('Rute jalan raya memakai koordinat GPS ponsel sebagai titik asal', () {
      final u = uriRuteJalan(const LatLon(-5.261, 119.9205), asal: const LatLon(-5.1477, 119.4327));
      expect(u.queryParameters['origin'], '-5.147700,119.432700');
      expect(u.queryParameters['destination'], '-5.261000,119.920500');
    });
  });

  group('Navigasi ke titik', () {
    test('titikPadaGaris mengikuti panjang garis', () {
      const a = LatLon(-5.0, 120.0), b = LatLon(-5.0, 120.01);
      final tengah = titikPadaGaris([a, b], Geo.jarak(a, b) / 2);
      expect(tengah.lon, closeTo(120.005, 0.0001));
      expect(titikPadaGaris([a, b], -5), a);
      expect(titikPadaGaris([a, b], 1e6), b);
    });

    testWidgets('Kembali menyusuri jejak: sisa jarak = panjang jejak yang sudah ditempuh', (tester) async {
      final app = await pumpApp(tester, lokasi: Routes.peta);
      await tester.pumpAndSettle();
      await tapSetelahScroll(tester, find.text('Mulai Rekam'));
      await tester.pumpAndSettle();

      final awal = DateTime.now();
      for (var i = 0; i < 5; i++) {
        app.lokasi.kirim(
          PosisiGps(
            titik: LatLon(posisiUji.lat + i * 0.0005, posisiUji.lon),
            akurasi: 5,
            waktu: awal.add(Duration(minutes: i)),
            elevasi: 2150.0 + i * 5,
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      final jejak = app.container.read(rekamanProvider).jejak;
      expect(jejak.length, greaterThanOrEqualTo(2));

      app.container.read(tujuanProvider.notifier).atur(const TujuanJejak());
      await tester.pump();
      final nav = app.container.read(navTujuanProvider)!;
      expect(nav.jarakM, closeTo(Geo.panjang(jejak), 15));
      // Arah kembali ke selatan (jejak dibuat berjalan ke utara).
      expect(nav.bearing, inInclusiveRange(150, 210));
      expect(find.text('Balik lewat jejak'), findsOneWidget);

      await tester.tap(find.text('Berhenti'));
      await tester.pump();
      expect(app.container.read(tujuanProvider), isNull);
      await app.container.read(rekamanProvider.notifier).selesai();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    });

    testWidgets('Lembar tujuan menawarkan pos jalur & menavigasi ke titik', (tester) async {
      final app = await pumpApp(tester, lokasi: Routes.peta);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Navigasi ke titik'));
      await tester.pumpAndSettle();
      expect(find.text('Kembali menyusuri jejak'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Puncak Bawakaraeng'), 200, scrollable: find.byType(Scrollable).last);
      // Semua pos ada dalam satu grup: item sudah dibangun walau belum terlihat, jadi pastikan terlihat dulu.
      await tester.ensureVisible(find.text('Puncak Bawakaraeng'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Puncak Bawakaraeng'));
      await tester.pumpAndSettle();
      final t = app.container.read(tujuanProvider);
      expect(t, isA<TujuanJalur>());
      final nav = app.container.read(navTujuanProvider)!;
      // Menyusuri jalur: lebih jauh dari garis lurus, dan garis panduan mengikuti titik-titik jalur.
      expect(nav.jarakM, greaterThan(Geo.jarak(posisiUji, nav.akhir)));
      expect(nav.garisPandu.length, greaterThan(3));
      expect(find.text('Menyusuri jalur'), findsOneWidget);
    });
  });

  group('GPS latar belakang', () {
    testWidgets('GPS berhenti saat aplikasi diminimalkan, kecuali sedang merekam', (tester) async {
      final app = await pumpApp(tester, lokasi: Routes.peta);
      await tester.pumpAndSettle();
      final lokasi = app.lokasi;
      final c = app.container;
      expect(lokasi.gpsAktif, isTrue);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      expect(lokasi.gpsAktif, isFalse, reason: 'tidak merekam → GPS mati di latar');

      c.read(modeLatarProvider.notifier).atur(true);
      await tester.pumpAndSettle();
      expect(lokasi.gpsAktif, isTrue, reason: 'merekam → GPS tetap jalan di latar');

      c.read(modeLatarProvider.notifier).atur(false);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(lokasi.gpsAktif, isTrue, reason: 'dibuka lagi → GPS aktif kembali');
    });
  });

  group('Baterai', () {
    test('Perkiraan sisa waktu dari laju turunnya baterai', () {
      fakeAsyncBaterai();
    });
  });

  group('Sinyal SOS', () {
    test('Pola kedip SOS: 3 pendek, 3 panjang, 3 pendek', () {
      final nyala = [
        for (final (n, ms) in polaSosMs)
          if (n) ms,
      ];
      expect(nyala, [250, 250, 250, 750, 750, 750, 250, 250, 250]);
    });

    testWidgets('Tombol senter & peluit SOS di layar Darurat', (tester) async {
      final alat = FakeAlatSinyal();
      final app = await pumpApp(tester, lokasi: Routes.darurat, alatSinyal: alat);
      await tester.pumpAndSettle();
      await tapSetelahScroll(tester, find.text('Peluit SOS'));
      await tester.pump();
      expect(alat.peluitBunyi, isTrue);
      expect(app.container.read(sinyalSosProvider).peluit, isTrue);
      await tester.tap(find.text('Senter SOS'));
      await tester.pump();
      expect(app.container.read(sinyalSosProvider).senter, isTrue);
      await tester.pump(const Duration(milliseconds: 300));
      await app.container.read(sinyalSosProvider.notifier).matikanSemua();
      expect(alat.senterNyala, isFalse);
      expect(alat.peluitBunyi, isFalse);
    });
  });

  testWidgets('Perlengkapan: isi templat, tambah barang + jumlah, centang dikemas', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.perlengkapan);
    await tester.pumpAndSettle();
    expect(find.text('Belum ada daftar bawaan'), findsOneWidget);

    await tester.tap(find.text('Mulai dari Templat Pendakian'));
    await tester.pumpAndSettle();
    final n = app.container.read(perlengkapanProvider).length;
    expect(n, templatPerlengkapan.length);

    // Tambah barang sendiri dengan jumlah 3.
    await tester.tap(find.text('Tambah Barang'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Trekking pole');
    await tester.tap(find.byTooltip('Tambah').last);
    await tester.pump();
    await tester.tap(find.byTooltip('Tambah').last);
    await tester.pump();
    await tester.tap(find.text('Tambahkan'));
    await tester.pumpAndSettle();
    final baru = app.container.read(perlengkapanProvider).last;
    expect(baru.nama, 'Trekking pole');
    expect(baru.jumlah, 3);

    // Centang headlamp sebagai sudah dikemas.
    await tester.tap(find.text('Headlamp'));
    await tester.pump();
    expect(app.container.read(perlengkapanProvider).firstWhere((b) => b.id == 't-headlamp').dikemas, isTrue);
    expect(find.text('1 dari ${n + 1} sudah dikemas'), findsOneWidget);
  });

  testWidgets('Tab Kompas diganti Perlengkapan; kompas penuh dibuka dari kompas mini', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    expect(find.text('Perlengkapan'), findsWidgets);
    await tester.longPress(find.byType(MiniCompass));
    await tester.pumpAndSettle();
    expect(find.byType(KompasScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(KompasScreen), findsNothing);
    expect(app.router.routeInformationProvider.value.uri.path, Routes.peta);
  });

  group('Pilih Gunung: pencarian & filter', () {
    Future<void> ketik(WidgetTester tester, String teks) async {
      await tester.enterText(find.byType(TextField).first, teks);
      await tester.pumpAndSettle();
    }

    testWidgets('Cari lewat nama tanpa "Gunung", singkatan Gn., dan kabupaten', (tester) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await ketik(tester, 'rinjani');
      expect(find.text('Gunung Rinjani'), findsOneWidget);
      expect(find.text('Gunung Semeru'), findsNothing);
      await ketik(tester, 'Gn. Semeru');
      expect(find.text('Gunung Semeru'), findsOneWidget);
      await ketik(tester, 'enrekang');
      expect(find.text('Gunung Latimojong'), findsOneWidget);
      await tester.tap(find.byTooltip('Hapus pencarian'));
      await tester.pumpAndSettle();
      expect(find.text('Gunung Bawakaraeng'), findsOneWidget);
      expect(find.text('Jalur Lengkap'), findsNothing);
    });

    Finder diSheet(String teks) => find.descendant(of: find.byType(BottomSheet), matching: find.text(teks));

    Future<void> ketukDiFilter(WidgetTester tester, String teks) async {
      final target = find.descendant(of: find.byType(BottomSheet), matching: find.text(teks));
      await tester.scrollUntilVisible(target, 200, scrollable: find.byType(Scrollable).last);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    testWidgets('Tanpa chip pulau: awalnya hanya gunung di pulau rencana (Sulawesi)', (tester) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      expect(find.text('Semua'), findsNothing);
      expect(find.text('Gunung di Sulawesi'), findsOneWidget);
      expect(find.text('Gunung Bawakaraeng'), findsOneWidget);
      expect(find.text('Gunung Merbabu'), findsNothing);
      expect(find.text('Gunung Rinjani'), findsNothing);
    });

    testWidgets('Filter: pilih pulau Jawa → gunungnya muncul di bawah & daftar berganti', (tester) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      // Pulau terpilih (Sulawesi) sudah menampilkan gunung-gunungnya.
      expect(diSheet('Gunung Lompobattang'), findsOneWidget);
      await ketukDiFilter(tester, 'Jawa');
      expect(diSheet('Gunung Lompobattang'), findsNothing);
      expect(diSheet('Gunung Merbabu'), findsOneWidget);
      await tester.tap(find.text('Terapkan Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Gunung di Jawa'), findsOneWidget);
      expect(find.text('25 gunung'), findsOneWidget);
      expect(find.text('Gunung Bawakaraeng'), findsNothing);
      expect(find.text('Gunung Andong'), findsOneWidget);
    });

    testWidgets('Filter: ketuk nama gunung di bawah pulau langsung membuka detailnya', (tester) async {
      final app = await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      await ketukDiFilter(tester, 'Gunung Klabat');
      expect(find.text('Jalur gunung ini belum dipetakan'), findsOneWidget); // detail Gunung Klabat terbuka
      expect(app.container.read(gunungProvider('klabat'))!.nama, 'Gunung Klabat');
    });

    testWidgets('Filter: hanya yang punya data jalur & urut tertinggi', (tester) async {
      await pumpApp(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      await ketukDiFilter(tester, 'Tertinggi');
      await ketukDiFilter(tester, 'Ada data jalur');
      await tester.tap(find.text('Terapkan Filter'));
      await tester.pumpAndSettle();
      // Bawakaraeng & Lembah Ramma punya data jalur.
      expect(find.text('2 gunung cocok · urut tertinggi'), findsOneWidget);
      expect(find.text('Gunung Lompobattang'), findsNothing);
      expect(find.text('2'), findsWidgets); // lencana jumlah filter aktif
    });

    testWidgets('Gunung di luar katalog dicari di OpenStreetMap lalu ditambahkan', (tester) async {
      final app = await pumpApp(tester);
      await tester.pumpAndSettle();
      await ketik(tester, 'tangkuban');
      expect(find.text('Tidak ada gunung di daftar yang cocok.'), findsOneWidget);
      await tester.tap(find.text('Cari "tangkuban" di seluruh Indonesia'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      expect(find.text('Gunung Tangkuban Parahu'), findsOneWidget);
      expect(find.text('Jalan Tangkuban Parahu'), findsNothing); // bukan gunung → disaring
      await tester.tap(find.text('Tambah'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      final g = app.container.read(gunungProvider('osm-node123'))!;
      expect(g.pulau, 'Jawa');
      expect(g.ketinggian, 2084);
      expect(g.adaDataJalur, isFalse);
      expect(find.textContaining('Unduh gunung ('), findsOneWidget);
      await tester.tap(find.textContaining('Unduh gunung ('));
      await tester.pumpAndSettle();
      expect(find.text('Jalur gunung ini belum dipetakan'), findsOneWidget);
    });
  });
}

/// Simulasi 30 menit: baterai turun 80% → 75% → perkiraan ±5 jam tersisa.
void fakeAsyncBaterai() {
  final service = _BateraiManual();
  final c = ProviderContainer(overrides: [bateraiServiceProvider.overrideWithValue(service)]);
  addTearDown(c.dispose);
  c.listen(bateraiProvider, (_, _) {});
  final n = c.read(bateraiProvider.notifier);
  // Isi riwayat langsung (waktu nyata tidak bisa dipercepat di sini).
  n.debugIsiRiwayat([(DateTime.now().subtract(const Duration(minutes: 30)), 80), (DateTime.now(), 75)]);
  final info = c.read(bateraiProvider)!;
  expect(info.level, 75);
  expect(info.sisa!.inMinutes, closeTo(450, 5)); // 6 menit/persen × 75%
}
