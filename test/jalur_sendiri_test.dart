import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:ropreny_maps/data/db/database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/core/geo/geo.dart';
import 'package:ropreny_maps/core/gpx/berkas_jalur.dart';
import 'package:ropreny_maps/core/router/routes.dart';
import 'package:ropreny_maps/data/jalur_pengguna.dart';
import 'package:ropreny_maps/data/models/jalur.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/features/jalur/rencana_state.dart';
import 'package:ropreny_maps/features/jalur/tambah_jalur.dart';
import 'package:ropreny_maps/features/jalur/widgets/gambar_jalur_map.dart';
import 'package:ropreny_maps/features/navigasi/navigasi_provider.dart';
import 'package:ropreny_maps/features/navigasi/rekaman_notifier.dart';
import 'package:ropreny_maps/features/navigasi/waktu_terang_provider.dart';

import 'helpers/test_app.dart';

/// Puncak Gunung Merbabu di katalog.
const _puncak = LatLon(-7.45424, 110.43969);

/// Jalur contoh ±3,3 km dari selatan menuju puncak, naik 900 m, dengan 3 waypoint.
/// [terbalik]: berkas berarah puncak → bawah (mis. rekaman turun).
String gpxContoh({bool terbalik = false}) {
  final titik = [
    for (var i = 0; i <= 30; i++) (lat: _puncak.lat - 0.03 + i * 0.001, lon: _puncak.lon, ele: 2240 + i * 30),
  ];
  final urut = terbalik ? titik.reversed : titik;
  return '''<?xml version="1.0" encoding="UTF-8"?>
<gpx version="1.1" creator="Strava" xmlns="http://www.topografix.com/GPX/1/1">
  <wpt lat="${_puncak.lat - 0.02}" lon="${_puncak.lon}"><ele>2540</ele><name>Pos 1</name></wpt>
  <wpt lat="${_puncak.lat - 0.01}" lon="${_puncak.lon + 0.0005}"><name>Sumber Air Kali</name></wpt>
  <wpt lat="${_puncak.lat}" lon="${_puncak.lon}"><name>Puncak Kenteng Songo</name></wpt>
  <wpt lat="${_puncak.lat - 0.2}" lon="${_puncak.lon}"><name>Warung jauh</name></wpt>
  <trk><name>Merbabu via Selo</name><trkseg>
${urut.map((t) => '    <trkpt lat="${t.lat}" lon="${t.lon}"><ele>${t.ele}</ele></trkpt>').join('\n')}
  </trkseg></trk>
</gpx>''';
}

const kmlContoh = '''<?xml version="1.0" encoding="UTF-8"?>
<kml xmlns="http://www.opengis.net/kml/2.2"><Document><name>Jalur KML</name>
  <Placemark><name>Garis</name><LineString><coordinates>
    110.43969,-7.48424,2240 110.43969,-7.46424,2700 110.43969,-7.45424,3140
  </coordinates></LineString></Placemark>
  <Placemark><name>Pos Bayangan</name><Point><coordinates>110.43969,-7.47424,2500</coordinates></Point></Placemark>
</Document></kml>''';

/// Peta gambar tiruan: tombol "ketuk" menambah titik berikutnya ±330 m ke arah puncak (11 ketukan = puncak).
Widget petaGambarUji(ArgGambarPeta a) => Column(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
    TextButton(
      key: const Key('uji-ketuk'),
      onPressed: () => a.onKetuk(LatLon(_puncak.lat - 0.03 + a.garis.length * 0.003, _puncak.lon)),
      child: Text('ketuk (${a.garis.length})'),
    ),
  ],
);

void main() {
  setUpAll(loadAppFonts);

  group('Membaca berkas', () {
    test('GPX: garis, nama, dan waypoint', () {
      final b = BacaBerkasJalur.baca(gpxContoh());
      expect(b.nama, 'Merbabu via Selo');
      expect(b.titik, hasLength(31));
      expect(b.titik.first.elevasi, 2240);
      expect(b.waypoint.map((w) => w.nama), contains('Sumber Air Kali'));
    });

    test('KML: LineString + Point (Google Earth)', () {
      final b = BacaBerkasJalur.baca(kmlContoh);
      expect(b.nama, 'Jalur KML');
      expect(b.titik, hasLength(3));
      expect(b.titik.first.titik.lat, closeTo(-7.48424, 1e-6));
      expect(b.titik.last.elevasi, 3140);
      expect(b.waypoint.single.nama, 'Pos Bayangan');
    });

    test('Berkas rusak / tanpa garis ditolak dengan pesan jelas', () {
      expect(() => BacaBerkasJalur.baca('bukan xml'), throwsFormatException);
      expect(() => BacaBerkasJalur.baca('<html></html>'), throwsFormatException);
      expect(
        () => BacaBerkasJalur.baca('<gpx><wpt lat="1" lon="1"><name>a</name></wpt></gpx>'),
        throwsA(isA<FormatException>().having((e) => e.message, 'pesan', contains('tidak berisi garis'))),
      );
    });

    test('Jenis titik ditebak dari namanya', () {
      expect(jenisDariNama('Mata Air Gumuk'), JenisPos.sumberAir);
      expect(jenisDariNama('Puncak Triangulasi'), JenisPos.puncak);
      expect(jenisDariNama('Basecamp Selo'), JenisPos.basecamp);
      expect(jenisDariNama('Simpang Kenteng'), JenisPos.persimpangan);
      expect(jenisDariNama('Pos 3 Batu Tulis'), JenisPos.pos);
    });
  });

  group('Draf jalur', () {
    testWidgets('Rekaman turun dibalik; waypoint jauh diabaikan; titik awal ditambahkan', (tester) async {
      final app = await pumpApp(tester);
      final gunung = app.container.read(gunungProvider('merbabu'))!;
      final b = BacaBerkasJalur.baca(gpxContoh(terbalik: true));
      final d = DrafJalur.dari(titik: b.titik, waypoint: b.waypoint, gunung: gunung);
      expect(d.dibalik, isTrue);
      expect(d.garis.last.lat, closeTo(_puncak.lat, 1e-6), reason: 'berakhir di puncak');
      expect(d.waypointDiabaikan, 1, reason: '"Warung jauh" 22 km dari garis');
      expect(d.pos.map((p) => p.nama), ['Titik awal', 'Pos 1', 'Sumber Air Kali', 'Puncak Kenteng Songo']);
      expect(d.pos.first.jenis, JenisPos.basecamp);
      expect(d.naikM, 900);
      expect(d.jauhDariGunung, isFalse);
    });

    testWidgets('Jalur di gunung lain ditandai jauh', (tester) async {
      final app = await pumpApp(tester);
      final rinjani = app.container.read(gunungProvider('rinjani'))!;
      final b = BacaBerkasJalur.baca(gpxContoh());
      expect(DrafJalur.dari(titik: b.titik, gunung: rinjani).jauhDariGunung, isTrue);
    });
  });

  group('Tambah jalur sendiri', () {
    testWidgets('Impor GPX ke gunung tanpa jalur → bisa dipilih & dipakai navigasi', (tester) async {
      final app = await pumpApp(
        tester,
        jalurDipilih: false,
        lokasi: Routes.detailGunung('merbabu'),
        tambahan: [pemilihBerkasProvider.overrideWithValue(() async => (nama: 'merbabu_selo.gpx', isi: gpxContoh()))],
      );
      await tester.pumpAndSettle();
      expect(app.container.read(gunungProvider('merbabu'))!.adaDataJalur, isFalse);

      await tapSetelahScroll(tester, find.text('Tambah Jalur Sendiri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Impor berkas GPX / KML'));
      await tester.pumpAndSettle();

      // Lembar pemeriksaan.
      expect(find.text('Periksa Jalur'), findsOneWidget);
      expect(find.text('Merbabu via Selo'), findsOneWidget); // nama dari berkas
      expect(find.text('+900 m'), findsOneWidget);
      expect(find.textContaining('1 titik di berkas diabaikan'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Via Selo');
      await tester.tap(find.text('Simpan Jalur'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();

      // Jalur tersimpan, langsung terpilih, dan gunung kini punya data jalur.
      expect(app.container.read(gunungProvider('merbabu'))!.adaDataJalur, isTrue);
      final jalur = app.container.read(jalurGunungProvider('merbabu')).single;
      expect(jalur.nama, 'Via Selo');
      expect(jalur.kode, 'A');
      expect(jalur.terverifikasi, isTrue);
      expect(jalur.pos.last.jenis, JenisPos.puncak);
      expect(jalur.pos.map((p) => p.jarakKm).toList(), orderedEquals([...jalur.pos.map((p) => p.jarakKm)]..sort()));

      await tester.tap(find.text('Gunakan Jalur Via Selo'));
      await tester.pumpAndSettle();
      expect(app.container.read(rencanaProvider)!.naikId, jalur.id);
      final aktif = app.container.read(jalurAktifProvider)!;
      expect(aktif.jalur.nama, 'Via Selo');
      expect(aktif.garis.length, greaterThan(10), reason: 'navigasi memakai garis berkas, bukan garis lurus');
    });

    testWidgets('Hapus jalur buatan dari Detail Jalur', (tester) async {
      final app = await pumpApp(tester, jalurDipilih: false);
      final gunung = app.container.read(gunungProvider('merbabu'))!;
      final b = BacaBerkasJalur.baca(gpxContoh());
      final id = await tester.runAsync(
        () => app.db.simpanJalurPengguna(
          DrafJalur.dari(
            titik: b.titik,
            waypoint: b.waypoint,
            gunung: gunung,
          ).keCompanion(gunungId: 'merbabu', nama: 'Via Selo', sumber: 'berkas merbabu_selo.gpx'),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      app.router.go(Routes.detailJalur('merbabu', 'u$id'));
      await tester.pumpAndSettle();
      expect(find.text('Buatan Saya'), findsOneWidget);

      await tapSetelahScroll(tester, find.text('Hapus Jalur Ini'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
      expect(app.container.read(jalurGunungProvider('merbabu')), isEmpty);
      expect(app.container.read(gunungProvider('merbabu'))!.adaDataJalur, isFalse);
    });

    testWidgets('Gambar jalur di peta: ketuk titik, tandai mata air, simpan dengan elevasi', (tester) async {
      final app = await pumpApp(
        tester,
        jalurDipilih: false,
        lokasi: Routes.detailGunung('merbabu'),
        tambahan: [gambarPetaBuilderProvider.overrideWithValue(petaGambarUji)],
      );
      await tester.pumpAndSettle();
      await tapSetelahScroll(tester, find.text('Tambah Jalur Sendiri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gambar di peta'));
      await tester.pumpAndSettle();
      expect(find.text('Gambar Jalur'), findsOneWidget);

      for (var i = 0; i < 6; i++) {
        await tester.tap(find.byKey(const Key('uji-ketuk')));
        await tester.pump();
      }
      // Tandai titik terakhir sebagai mata air.
      await tester.tap(find.text('Tandai Titik'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mata air'));
      await tester.pump();
      await tester.tap(find.text('Simpan Titik'));
      await tester.pumpAndSettle();
      // Salah ketuk → urungkan → ketuk lagi sampai puncak.
      await tester.tap(find.byKey(const Key('uji-ketuk')));
      await tester.pump();
      await tester.tap(find.byTooltip('Urungkan'));
      await tester.pump();
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byKey(const Key('uji-ketuk')));
        await tester.pump();
      }
      expect(find.textContaining('11 titik'), findsOneWidget);
      expect(find.textContaining('1 titik penting'), findsOneWidget);

      await tester.tap(find.text('Lanjut'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pumpAndSettle();
      expect(find.text('Periksa Jalur'), findsOneWidget);
      await tester.tap(find.text('Simpan Jalur'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();

      final jalur = app.container.read(jalurGunungProvider('merbabu')).single;
      expect(jalur.nama, 'Merbabu');
      expect(jalur.geometri.length, greaterThan(100), reason: 'garis dirapatkan tiap ±30 m');
      expect(jalur.profil, isNotEmpty, reason: 'ketinggian diambil dari Open-Meteo');
      expect(
        jalur.pos.map((p) => p.jenis),
        containsAllInOrder([JenisPos.basecamp, JenisPos.sumberAir, JenisPos.puncak]),
      );
      expect(find.text('Gunakan Jalur Merbabu'), findsOneWidget); // kembali ke detail, jalur terpilih
    });

    testWidgets('Gunung tanpa jalur: buka peta & rekam di lapangan tanpa memilih jalur', (tester) async {
      final app = await pumpApp(tester, lokasi: Routes.detailGunung('merbabu'));
      await tester.pumpAndSettle();
      await tapSetelahScroll(tester, find.text('Buka Peta & Rekam Jalur di Lapangan'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Gunung Merbabu belum punya jalur'), findsOneWidget);
      // Rencana Bawakaraeng tidak dipakai di peta Merbabu (tidak ada peringatan keluar jalur palsu).
      expect(app.container.read(jalurAktifProvider), isNull);

      await tapSetelahScroll(tester, find.text('Mulai Rekam'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      expect(app.container.read(rekamanProvider).status, StatusRekam.merekam);
      final track = await tester.runAsync(() => app.db.track(app.container.read(rekamanProvider).trackId!));
      expect(track!.gunungId, 'merbabu');
      expect(track.jalurNaikId, isNull);

      // Memilih jalur mengakhiri mode ini.
      app.container
          .read(rencanaProvider.notifier)
          .atur(const RencanaPendakian(gunungId: 'bawakaraeng', naikId: 'lembanna', turunId: 'lembanna'));
      expect(app.container.read(gunungPetaProvider), isNull);
    });

    testWidgets('Kelola titik penting jalur hasil impor: tambah area camp & titik sinyal, hapus pos', (tester) async {
      final app = await pumpApp(
        tester,
        jalurDipilih: false,
        tambahan: [
          // Ketukan uji: tengah jalur (dekat garis) dan 2 km di luar garis.
          gambarPetaBuilderProvider.overrideWithValue(
            (a) => Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => a.onKetuk(LatLon(_puncak.lat - 0.015, _puncak.lon + 0.0003)),
                  child: const Text('uji-dekat'),
                ),
                TextButton(
                  onPressed: () => a.onKetuk(LatLon(_puncak.lat - 0.015, _puncak.lon + 0.02)),
                  child: const Text('uji-jauh'),
                ),
              ],
            ),
          ),
        ],
      );
      final gunung = app.container.read(gunungProvider('merbabu'))!;
      final b = BacaBerkasJalur.baca(gpxContoh());
      final id = await tester.runAsync(
        () => app.db.simpanJalurPengguna(
          DrafJalur.dari(
            titik: b.titik,
            waypoint: b.waypoint,
            gunung: gunung,
          ).keCompanion(gunungId: 'merbabu', nama: 'Via Selo', sumber: 'berkas merbabu_selo.gpx'),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      app.router.go(Routes.detailJalur('merbabu', 'u$id'));
      await tester.pumpAndSettle();
      await tapSetelahScroll(tester, find.text('Kelola Titik Penting (4)'));
      await tester.pumpAndSettle();
      expect(find.text('Titik Penting'), findsOneWidget);

      // Tambah area camp.
      await tester.tap(find.text('uji-dekat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Area camp'));
      await tester.pump();
      await tester.tap(find.text('Simpan Titik'));
      await tester.pumpAndSettle();
      // Ubah jadi titik sinyal dengan nama sendiri.
      await tester.tap(find.widgetWithText(ListTile, 'Area camp'));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ada sinyal HP'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).last, 'Sinyal Telkomsel');
      await tester.tap(find.text('Simpan Titik'));
      await tester.pumpAndSettle();
      // Hapus Pos 1.
      await tester.tap(find.byTooltip('Hapus Pos 1'));
      await tester.pump();
      // Di luar garis ditolak.
      await tester.tap(find.text('uji-jauh'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Terlalu jauh dari garis jalur'), findsOneWidget);

      await tester.tap(find.text('Simpan Titik Penting'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
      final jalur = app.container.read(jalurProvider('u$id'))!;
      expect(jalur.pos.map((p) => p.nama), [
        'Titik awal',
        'Sinyal Telkomsel',
        'Sumber Air Kali',
        'Puncak Kenteng Songo',
      ]);
      expect(jalur.pos[1].jenis, JenisPos.sinyal);
    });

    testWidgets('Tandai titik: semua kategori terlihat, Pos bernomor otomatis', (tester) async {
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
      await tester.runAsync(() => app.container.read(rekamanProvider.notifier).mulai(gunungId: 'bawakaraeng'));
      await tester.pumpAndSettle();
      Future<void> bukaSheet() async {
        await tapSetelahScroll(tester, find.byTooltip('Tandai titik'));
        await tester.pumpAndSettle();
      }

      Future<void> tandai({String? kategori}) async {
        await bukaSheet();
        if (kategori != null) {
          await tester.tap(find.text(kategori));
          await tester.pump();
        }
        await tester.tap(find.text('Simpan Titik'));
        // Penyimpanan ke database butuh beberapa putaran async nyata; tunggu sampai lembar tertutup.
        await tester.pump();
        for (var i = 0; i < 50 && find.text('Menyimpan…').evaluate().isNotEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pumpAndSettle();
        // Tunggu snackbar "Titik tersimpan" hilang agar tidak menutupi tombol.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      }

      await bukaSheet();
      for (final k in [
        'Pos',
        'Basecamp',
        'Puncak',
        'Persimpangan',
        'Shelter / Pondok',
        'Ada Sinyal HP',
        'Sumber Air',
      ]) {
        expect(find.text(k), findsOneWidget, reason: k);
      }
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      await tandai(kategori: 'Basecamp');
      await tandai(); // Pos (bawaan)
      await tandai();
      final wp = await tester.runAsync(() => app.db.waypointTrack(app.container.read(rekamanProvider).trackId!));
      expect(wp!.map((w) => (w.nama, w.kategori)), [('Basecamp', 'basecamp'), ('Pos 1', 'pos'), ('Pos 2', 'pos')]);
    });

    testWidgets('Rekaman → jalur: kategori titik menjadi jenis pos (bukan ditebak dari nama)', (tester) async {
      final app = await pumpApp(tester, jalurDipilih: false, lokasi: Routes.detailGunung('merbabu'));
      await tester.runAsync(() async {
        final db = app.db;
        final id = await db.mulaiTrack(gunungId: 'merbabu');
        final b = BacaBerkasJalur.baca(gpxContoh());
        for (final (i, t) in b.titik.indexed) {
          await db.tambahTitik(
            TitikTracksCompanion.insert(
              trackId: id,
              lat: t.titik.lat,
              lon: t.titik.lon,
              elevasi: Value(t.elevasi),
              akurasi: 5,
              waktu: DateTime(2026, 11, 20, 6).add(Duration(minutes: i * 5)),
            ),
          );
        }
        Future<void> wp(String nama, String kategori, LatLon p) => db
            .simpanWaypoint(
              WaypointsCompanion.insert(
                trackId: Value(id),
                nama: nama,
                kategori: kategori,
                lat: p.lat,
                lon: p.lon,
                dibuat: DateTime.now(),
              ),
            )
            .then((_) {});
        await wp('Kali Kuning', 'sumberAir', LatLon(_puncak.lat - 0.015, _puncak.lon));
        await wp('Watu Gubug', 'tenda', LatLon(_puncak.lat - 0.008, _puncak.lon));
        await db.perbaruiStatistik(id, jarakM: 3300, naikM: 900, turunM: 0);
        await db.selesaiTrack(id);
      });
      await tester.pumpAndSettle();
      await tapSetelahScroll(tester, find.text('Tambah Jalur Sendiri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dari rekaman pendakian saya'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ListTile).last);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan Jalur'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
      final jalur = app.container.read(jalurGunungProvider('merbabu')).single;
      final jenis = {for (final p in jalur.pos) p.nama: p.jenis};
      expect(jenis['Kali Kuning'], JenisPos.sumberAir);
      expect(jenis['Watu Gubug'], JenisPos.camp);
    });

    testWidgets('Perbarui jalur: garis baru dari GPX, titik yang tak lagi di jalur dibuang', (tester) async {
      // Jalur baru: bagian tengah bergeser ±550 m ke timur (jalur lama longsor).
      String gpxBaru() {
        final t = [
          for (var i = 0; i <= 30; i++)
            (lat: _puncak.lat - 0.03 + i * 0.001, lon: _puncak.lon + (i > 5 && i < 25 ? 0.005 : 0), ele: 2240 + i * 30),
        ];
        final isi = t.map((p) => '<trkpt lat="${p.lat}" lon="${p.lon}"><ele>${p.ele}</ele></trkpt>').join();
        return '<gpx version="1.1"><trk><name>Selo baru</name><trkseg>$isi</trkseg></trk></gpx>';
      }

      final app = await pumpApp(
        tester,
        jalurDipilih: false,
        tambahan: [pemilihBerkasProvider.overrideWithValue(() async => (nama: 'selo_2027.gpx', isi: gpxBaru()))],
      );
      final gunung = app.container.read(gunungProvider('merbabu'))!;
      final b = BacaBerkasJalur.baca(gpxContoh());
      final id = await tester.runAsync(
        () => app.db.simpanJalurPengguna(
          DrafJalur.dari(
            titik: b.titik,
            waypoint: b.waypoint,
            gunung: gunung,
          ).keCompanion(gunungId: 'merbabu', nama: 'Via Selo', sumber: 'berkas merbabu_selo.gpx'),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      app.router.go(Routes.detailJalur('merbabu', 'u$id'));
      await tester.pumpAndSettle();
      await tapSetelahScroll(tester, find.text('Bila jalur di lapangan berubah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dari berkas GPX / KML'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
      expect(find.text('Periksa Pembaruan'), findsOneWidget);
      expect(find.textContaining('2 titik lama tidak lagi berada di jalur'), findsOneWidget);
      expect(find.textContaining('Pos 1, Sumber Air Kali'), findsOneWidget);

      await tester.tap(find.text('Perbarui Jalur'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
      final jalur = app.container.read(jalurProvider('u$id'))!;
      expect(jalur.nama, 'Via Selo', reason: 'nama jalur tetap');
      expect(jalur.pos.map((p) => p.nama), ['Titik awal', 'Puncak Kenteng Songo']);
      expect(jalur.geometri.any((p) => p.lon > _puncak.lon + 0.004), isTrue, reason: 'garis baru dipakai');
      expect(jalur.sumber, contains('diperbarui'));
      expect(find.text('Jalur Via Selo diperbarui.'), findsOneWidget);
    });

    testWidgets('Titik tandaan di jalur buatan → "Jadikan pos" memindahkannya ke pos jalur', (tester) async {
      final app = await pumpApp(tester, jalurDipilih: false);
      final gunung = app.container.read(gunungProvider('merbabu'))!;
      final b = BacaBerkasJalur.baca(gpxContoh());
      final id = await tester.runAsync(
        () => app.db.simpanJalurPengguna(
          DrafJalur.dari(
            titik: b.titik,
            gunung: gunung,
          ).keCompanion(gunungId: 'merbabu', nama: 'Via Selo', sumber: 'x'),
        ),
      );
      await tester.pump();
      await tester.runAsync(
        () => app.db.simpanWaypoint(
          WaypointsCompanion.insert(
            gunungId: const Value('merbabu'),
            nama: 'Sabana 1',
            kategori: 'tenda',
            lat: _puncak.lat - 0.012,
            lon: _puncak.lon + 0.0004,
            dibuat: DateTime.now(),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      app.container
          .read(rencanaProvider.notifier)
          .atur(RencanaPendakian(gunungId: 'merbabu', naikId: 'u$id', turunId: 'u$id'));
      app.router.go(Routes.jalur);
      await tester.pumpAndSettle();
      await tapSetelahScroll(tester, find.text('Jadikan pos'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();

      final jalur = app.container.read(jalurProvider('u$id'))!;
      expect(jalur.pos.map((p) => p.nama), ['Titik awal', 'Sabana 1', 'Puncak Merbabu']);
      expect(jalur.pos[1].jenis, JenisPos.camp);
      expect(await tester.runAsync(() => app.db.semuaWaypoint().first), isEmpty, reason: 'dipindah, bukan digandakan');
      expect(find.text('Tandaanmu'), findsNothing);
    });
  });
}
