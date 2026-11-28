import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/features/navigasi/waktu_terang_provider.dart';
import 'package:ropreny_maps/core/geo/geo.dart';
import 'package:ropreny_maps/core/router/routes.dart';
import 'package:ropreny_maps/core/sensors/sensor_services.dart';
import 'package:ropreny_maps/data/db/database.dart';
import 'package:ropreny_maps/data/katalog/katalog.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/features/cuaca/screens/cuaca_screen.dart';
import 'package:ropreny_maps/features/darurat/screens/darurat_screen.dart';
import 'package:ropreny_maps/features/gunung/screens/detail_gunung_screen.dart';
import 'package:ropreny_maps/features/gunung/screens/pilih_gunung_screen.dart';
import 'package:ropreny_maps/features/jalur/screens/bandingkan_jalur_screen.dart';
import 'package:ropreny_maps/features/jalur/screens/detail_jalur_screen.dart';
import 'package:ropreny_maps/features/jalur/screens/jalur_screen.dart';
import 'package:ropreny_maps/features/jalur/screens/rencana_pendakian_screen.dart';
import 'package:ropreny_maps/features/persiapan/screens/perlengkapan_screen.dart';
import 'package:ropreny_maps/features/navigasi/rekaman_notifier.dart';
import 'package:ropreny_maps/features/navigasi/sensor_providers.dart';
import 'package:ropreny_maps/features/onboarding/screens/izin_lokasi_screen.dart';
import 'package:ropreny_maps/features/onboarding/screens/onboarding_screen.dart';
import 'package:ropreny_maps/features/pendakian/screens/ringkasan_screen.dart';
import 'package:ropreny_maps/features/peta/peta_state.dart';
import 'package:ropreny_maps/features/kompas/widgets/compass_dial.dart';
import 'package:ropreny_maps/features/peta/screens/peta_layar_penuh_screen.dart';
import 'package:ropreny_maps/features/peta/screens/peta_navigasi_screen.dart';
import 'package:ropreny_maps/features/peta/screens/peta_peringatan_screen.dart';
import 'package:ropreny_maps/features/profil/screens/pengaturan_screen.dart';
import 'package:ropreny_maps/features/profil/screens/saya_screen.dart';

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

  testWidgets('Alur 1: onboarding 01 → 02 → 03 (izin) → 04', (tester) async {
    await pumpApp(tester, onboardingSelesai: false);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Navigasi Tanpa Sinyal'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Unduh Peta Sebelum Berangkat'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.byType(IzinLokasiScreen), findsOneWidget);

    await tester.tap(find.text('Izinkan Lokasi'));
    await tester.pumpAndSettle();
    expect(find.byType(PilihGunungScreen), findsOneWidget);
  });

  testWidgets('"Lewati" di 01 langsung ke 04', (tester) async {
    await pumpApp(tester, onboardingSelesai: false);
    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
    expect(find.byType(PilihGunungScreen), findsOneWidget);
  });

  testWidgets('Alur 2: 04 → 05 → 06/07/08 → 09', (tester) async {
    final app = await pumpApp(tester, jalurDipilih: false, paketAwal: []);
    expect(find.byType(PilihGunungScreen), findsOneWidget);

    await tapSetelahScroll(tester, find.text('Gunung Bawakaraeng'));
    await tester.pumpAndSettle();
    expect(find.byType(DetailGunungScreen), findsNothing);
    await tester.tap(find.textContaining('Unduh gunung ('));
    await tester.pumpAndSettle();
    expect(find.byType(DetailGunungScreen), findsOneWidget);

    await tester.scrollUntilVisible(
      find.textContaining('Basecamp Lembanna (Pata'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tapSetelahScroll(tester, find.text('Lihat pos & profil elevasi').first);
    await tester.pumpAndSettle();
    expect(find.byType(DetailJalurScreen), findsOneWidget);

    app.router.go(Routes.bandingkanJalur('bawakaraeng'));
    await tester.pumpAndSettle();
    expect(find.byType(BandingkanJalurScreen), findsOneWidget);
    await tapSetelahScroll(tester, find.text('Pilih B'));
    await tester.pumpAndSettle();
    expect(find.text('Jalur Tassoso'), findsOneWidget);

    app.router.go(Routes.rencanaPendakian('bawakaraeng'));
    await tester.pumpAndSettle();
    expect(find.byType(RencanaPendakianScreen), findsOneWidget);
    expect(find.text('Turun di basecamp berbeda'), findsOneWidget);

    await tester.tap(find.text('Simpan & Mulai Navigasi'));
    await tester.pumpAndSettle();
    expect(find.byType(PetaNavigasiScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Bottom navigation berpindah tab (09 → 13 → 15 → 18 → 14)', (tester) async {
    await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    expect(find.byType(PetaNavigasiScreen), findsOneWidget);
    for (final (tab, layar) in [
      ('Perlengkapan', PerlengkapanScreen),
      ('Cuaca', CuacaScreen),
      ('Saya', SayaScreen),
      ('Jalur', JalurScreen),
      ('Peta', PetaNavigasiScreen),
    ]) {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
      await tester.pumpAndSettle();
      expect(find.byType(layar), findsOneWidget, reason: 'tab $tab');
    }
  });

  testWidgets('09 memakai GPS: pos berikutnya & ETA dihitung dari posisi', (tester) async {
    await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    expect(find.textContaining('GPS Akurat'), findsOneWidget);
    expect(find.text('Menuju Pos 3 Simpang Lembah Ramma'), findsOneWidget);
    expect(find.text('Estimasi Tiba'), findsOneWidget);
  });

  testWidgets('Alur 3: 09 → 10 (Terapkan) dan 11 (Simpan Titik ke database)', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Jenis peta'));
    await tester.pumpAndSettle();
    expect(find.text('Jenis & Lapisan Peta'), findsOneWidget);
    await tester.tap(find.text('Jalur Alternatif'));
    await tester.tap(find.text('Terapkan Tampilan'));
    await tester.pumpAndSettle();
    expect(app.container.read(lapisanPetaProvider).jalurAlternatif, isFalse);

    await tapSetelahScroll(tester, find.byTooltip('Tandai titik'));
    await tester.pumpAndSettle();
    expect(find.text('Tandai Titik Penting'), findsOneWidget);
    await tester.tap(find.text('Simpan Titik'));
    await tester.pumpAndSettle();
    expect(find.text('Titik tersimpan'), findsOneWidget);
    final tersimpan = await tester.runAsync(() => app.db.semuaWaypoint().first);
    expect(tersimpan, hasLength(1));
    expect(tersimpan!.single.lat, posisiUji.lat);
  });

  testWidgets('Alur 3: simulasi peringatan → Arahkan Kembali → 09', (tester) async {
    await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simulasi: Lihat Peringatan Percabangan'));
    await tester.pumpAndSettle();
    expect(find.byType(PetaPeringatanScreen), findsOneWidget);
    expect(find.text('Kamu Masuk Jalur Tassoso (B)'), findsOneWidget);

    await tapSetelahScroll(tester, find.text('Arahkan Kembali ke Jalur A (Lembanna)'));
    await tester.pumpAndSettle();
    expect(find.byType(PetaNavigasiScreen), findsOneWidget);
  });

  testWidgets('Rekam jejak nyata: mulai → titik GPS → selesai → ringkasan → riwayat', (tester) async {
    // Jam tetap pagi agar peringatan "gelap sebentar lagi" tidak menutupi layar saat test dijalankan sore hari.
    final app = await pumpApp(
      tester,
      lokasi: Routes.peta,
      tambahan: [
        jamSekarangProvider.overrideWithValue(() => DateTime(2026, 11, 26, 9, 45)),
        matahariProvider.overrideWithValue((
          terbit: DateTime(2026, 11, 26, 5, 37),
          terbenam: DateTime(2026, 11, 26, 17, 59),
        )),
      ],
    );
    await tester.pumpAndSettle();

    await tapSetelahScroll(tester, find.text('Mulai Rekam'));
    await tester.pumpAndSettle();
    expect(app.container.read(rekamanProvider).status, StatusRekam.merekam);

    // Berjalan ±220 m menjauhi persimpangan Pos 3 dalam 4 menit.
    final awal = DateTime.now();
    for (var i = 0; i < 5; i++) {
      app.lokasi.kirim(
        PosisiGps(
          titik: LatLon(posisiUji.lat + i * 0.0005, posisiUji.lon - i * 0.0001),
          akurasi: 5,
          waktu: awal.add(Duration(minutes: i)),
          elevasi: 2150.0 + i * 10,
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    expect(app.container.read(rekamanProvider).jarakM, greaterThan(200));

    await tester.ensureVisible(find.text('Merekam jalur'));
    await tester.longPress(find.text('Merekam jalur'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(find.byType(RingkasanScreen), findsOneWidget);
    expect(find.text('Gunung Bawakaraeng'), findsOneWidget);

    await tapSetelahScroll(tester, find.text('Selesai · Lihat Riwayat'));
    await tester.pumpAndSettle();
    expect(find.byType(SayaScreen), findsOneWidget);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(find.text('Pendaki pemula · 1 pendakian'), findsOneWidget);

    await tapSetelahScroll(tester, find.text('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.byType(PengaturanScreen), findsOneWidget);
    // Pengaturan tersimpan otomatis; kembali lewat tombol di app bar.
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(SayaScreen), findsOneWidget);
  });

  testWidgets('Jalan pelan: garis jejak tetap tersambung & mengikuti posisi terkini', (tester) async {
    final app = await pumpApp(
      tester,
      lokasi: Routes.peta,
      tambahan: [
        jamSekarangProvider.overrideWithValue(() => DateTime(2026, 11, 26, 9, 45)),
        matahariProvider.overrideWithValue((
          terbit: DateTime(2026, 11, 26, 5, 37),
          terbenam: DateTime(2026, 11, 26, 17, 59),
        )),
      ],
    );
    await tester.pumpAndSettle();
    await tapSetelahScroll(tester, find.text('Mulai Rekam'));
    await tester.pumpAndSettle();
    expect(app.container.read(rekamanProvider).jejak, hasLength(1), reason: 'garis berawal dari posisi saat mulai');

    // 20 langkah @1,5 m, akurasi GPS 10 m: tiap langkah lebih kecil dari derau, tapi terkumpul.
    const langkahDerajat = 1.5 / 111320;
    final awal = DateTime.now();
    for (var i = 1; i <= 20; i++) {
      app.lokasi.kirim(
        PosisiGps(
          titik: LatLon(posisiUji.lat + i * langkahDerajat, posisiUji.lon),
          akurasi: 10,
          waktu: awal.add(Duration(seconds: i * 2)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    final r = app.container.read(rekamanProvider);
    expect(r.jejak.length, greaterThanOrEqualTo(6), reason: 'titik ditambah tiap ±4 m, tidak terputus');
    expect(r.jarakM, closeTo(28, 4));

    // Di peta, garis selalu diteruskan sampai titik posisi terkini.
    final kini = app.container.read(posisiProvider).value!.titik;
    final garis = garisJejakLangsung(r.jejak, kini, merekam: true);
    expect(garis.last, kini);
    expect(garisJejakLangsung(r.jejak, kini, merekam: false), r.jejak);

    // Diam di tempat dengan GPS bergetar ±1 m: tidak menambah coretan.
    final sebelum = r.jejak.length;
    for (var i = 0; i < 5; i++) {
      app.lokasi.kirim(
        PosisiGps(
          titik: LatLon(kini.lat + (i.isEven ? 1 : -1) * langkahDerajat * 0.6, kini.lon),
          akurasi: 10,
          waktu: awal.add(Duration(seconds: 60 + i * 2)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(app.container.read(rekamanProvider).jejak.length, sebelum);

    // GPS lemah (±98 m, mis. di dalam ruangan/hutan rapat): garis tetap bertambah,
    // tapi jarak tidak dihitung agar statistik tidak menggelembung karena derau.
    final jarakSebelum = app.container.read(rekamanProvider).jarakM;
    for (var i = 1; i <= 3; i++) {
      app.lokasi.kirim(
        PosisiGps(
          titik: LatLon(kini.lat + i * 8 / 111320, kini.lon),
          akurasi: 98,
          waktu: awal.add(Duration(seconds: 80 + i * 4)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    final lemah = app.container.read(rekamanProvider);
    expect(lemah.jejak.length, sebelum + 3);
    expect(lemah.jarakM, jarakSebelum);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  });

  testWidgets('Peringatan keluar jalur terpicu di jalur terverifikasi (GPX)', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.peta);
    // Jalur A diverifikasi dengan GPX (memakai geometri yang sama).
    final garis = Katalog.jalur.first.geometri.map((p) => '${p.lat},${p.lon},').join(';');
    await tester.runAsync(
      () => app.db.simpanJalurImpor(
        JalurImporCompanion.insert(jalurId: 'lembanna', nama: 'Survei', titik: garis, dibuat: DateTime.now()),
      ),
    );
    await tester.pumpAndSettle();
    await tapSetelahScroll(tester, find.text('Mulai Rekam'));
    await tester.pumpAndSettle();

    // 3 titik berturut-turut ±110 m di timur jalur.
    final awal = DateTime.now();
    for (var i = 0; i < 4; i++) {
      app.lokasi.kirim(
        PosisiGps(
          titik: LatLon(posisiUji.lat, posisiUji.lon + (i == 0 ? 0 : 0.001)),
          akurasi: 4,
          waktu: awal.add(Duration(minutes: i)),
          elevasi: 2150,
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(find.byType(PetaPeringatanScreen), findsOneWidget);
    expect(find.text('Keluar jalur'), findsOneWidget);
    expect(app.container.read(rekamanProvider).jumlahPeringatan, 1);
  });

  testWidgets('16 Darurat menampilkan koordinat GPS asli', (tester) async {
    await pumpApp(tester, lokasi: Routes.darurat);
    await tester.pumpAndSettle();
    expect(find.byType(DaruratScreen), findsOneWidget);
    expect(find.text(Geo.dmsLengkap(posisiUji)), findsOneWidget);
  });

  testWidgets('15 Cuaca memuat prakiraan & menyimpannya', (tester) async {
    await pumpApp(tester, lokasi: Routes.cuaca);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(find.text('Gunung Bawakaraeng'), findsOneWidget);
    expect(find.text('11°C'), findsWidgets);
  });

  testWidgets('Unduh dari daftar: tombol unduh berganti tanda tersimpan', (tester) async {
    final app = await pumpApp(tester);
    await tester.pumpAndSettle();
    await tapSetelahScroll(tester, find.byTooltip('Unduh peta Gunung Lompobattang (± 8 MB)'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(app.container.read(gunungProvider('lompobattang'))!.siapOffline, isTrue);
    expect(find.byTooltip('Unduh peta Gunung Lompobattang (± 8 MB)'), findsNothing);
  });

  test('Jumlah jalur di katalog sesuai data jalur yang benar-benar ada', () {
    for (final g in Katalog.gunung) {
      final ada = Katalog.jalur.where((j) => j.gunungId == g.id).length;
      expect(g.jumlahJalur, ada, reason: g.nama);
    }
  });

  testWidgets('Gunung tanpa data jalur: tidak ada jalur untuk dipilih & dijelaskan', (tester) async {
    await pumpApp(tester, lokasi: Routes.detailGunung('rinjani'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Jalur gunung ini belum dipetakan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Jalur gunung ini belum dipetakan'), findsOneWidget);
    expect(find.textContaining('Lihat & Pilih Jalur'), findsNothing);
  });

  testWidgets('Darurat tidak mengklaim transmisi otomatis', (tester) async {
    await pumpApp(tester, lokasi: Routes.darurat);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.textContaining('TRANSMISI'), findsNothing);
    expect(find.text('Koordinat siap dibagikan'), findsOneWidget);
  });

  testWidgets('Tanpa jalur dipilih: peta & tab Jalur meminta memilih jalur, rekam diblokir', (tester) async {
    await pumpApp(tester, lokasi: Routes.peta, jalurDipilih: false);
    await tester.pumpAndSettle();
    expect(find.text('Belum memilih jalur'), findsOneWidget);
    await tapSetelahScroll(tester, find.text('Mulai Rekam'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih gunung & jalur dulu sebelum merekam.'), findsOneWidget);

    await tester.tap(find.text('Jalur').last);
    await tester.pumpAndSettle();
    expect(find.text('Belum ada jalur dipilih'), findsOneWidget);
  });

  testWidgets('Detail Gunung: wajib memilih jalur dulu, baru tombol Gunakan aktif', (tester) async {
    final app = await pumpApp(tester, lokasi: Routes.detailGunung('bawakaraeng'), jalurDipilih: false);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Pilih jalur'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Pilih jalur'), findsOneWidget);
    final belum = find.ancestor(of: find.text('Pilih jalur di atas dulu'), matching: find.byType(FilledButton));
    expect(tester.widget<FilledButton>(belum).onPressed, isNull);

    await tapSetelahScroll(tester, find.textContaining('Basecamp Lembanna (Pata'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gunakan Jalur Lembanna'));
    await tester.pumpAndSettle();
    expect(app.router.routeInformationProvider.value.uri.path, Routes.peta);
    expect(find.text('Belum memilih jalur'), findsNothing);
  });

  testWidgets('Peta layar penuh menampilkan kompas & bisa ditutup', (tester) async {
    await pumpApp(tester, lokasi: Routes.peta);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Layar penuh'));
    await tester.pumpAndSettle();
    expect(find.byType(PetaLayarPenuhScreen), findsOneWidget);
    expect(find.byType(MiniCompass), findsOneWidget);
    await tester.tap(find.byTooltip('Keluar layar penuh'));
    await tester.pumpAndSettle();
    expect(find.byType(PetaLayarPenuhScreen), findsNothing);
  });
}
