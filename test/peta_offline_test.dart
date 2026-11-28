import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ropreny_maps/data/models/gunung.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/features/peta/map/mapbox_offline.dart';
import 'package:ropreny_maps/features/peta/map/peta_offline_service.dart';
import 'package:ropreny_maps/features/peta/map/satelit_offline.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fakes.dart';

class _PaketUji extends FakeOfflineService implements SatelitOfflineService {
  final region = <String, int>{};
  final progres = StreamController<ProgresUnduh>();
  bool gagalBaca = false;
  bool gagalHapus = false;
  final permintaanUnduh = <String>[];

  @override
  Future<Map<String, int>> daftar() async {
    if (gagalBaca) throw StateError('gagal baca');
    return Map.of(region);
  }

  @override
  Stream<ProgresUnduh> unduh(Gunung g) {
    permintaanUnduh.add(g.id);
    return progres.stream;
  }

  @override
  Future<void> hapus(String id) async {
    if (gagalHapus) throw StateError('gagal hapus');
    region.remove(id);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const id = 'bawakaraeng';
  late ProviderContainer container;
  late _PaketUji paket;
  late _PaketUji satelit;
  late DaftarGunungNotifier daftar;
  Gunung gunung() => container.read(gunungProvider(id))!;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = databaseUji();
    paket = _PaketUji();
    satelit = _PaketUji();
    container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        petaOfflineServiceProvider.overrideWithValue(paket),
        satelitOfflineServiceProvider.overrideWithValue(satelit),
      ],
    );
    daftar = container.read(daftarGunungProvider.notifier);
    await daftar.muatUlangStatus();
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  });

  test('Instalasi baru: seluruh gunung menunggu unduhan Standar dan Satelit', () async {
    final katalog = container.read(gunungRepositoryProvider).semuaGunung();
    expect(katalog.map((g) => g.id), containsAll(['bawakaraeng', 'lembah-ramma']));
    expect(katalog.map((g) => g.status), everyElement(StatusPaket.tersedia));

    await container.read(paketSatelitProvider.notifier).muatUlang();
    expect(container.read(daftarGunungProvider).map((g) => g.status), everyElement(StatusPaket.tersedia));
    expect(container.read(paketSatelitProvider), isEmpty);
    expect(container.read(penyimpananTerpakaiProvider), 0);
    expect(paket.permintaanUnduh, isEmpty);
    expect(satelit.permintaanUnduh, isEmpty);
  });

  test('Progres selesai tanpa region tersimpan tidak dianggap berhasil', () async {
    final proses = daftar.unduh(id);
    expect(await daftar.unduh(id), isNotNull);
    expect(await daftar.hapus(id), isNotNull);
    paket.progres.add(const ProgresUnduh(1, 1024));
    await paket.progres.close();
    expect(await proses, isNotNull);
    expect(gunung().status, StatusPaket.tersedia);
  });

  test('Unduhan peta Standar bisa dibatalkan di tengah jalan', () async {
    final proses = daftar.unduh(id);
    await Future<void>.delayed(Duration.zero);
    expect(gunung().status, StatusPaket.mengunduh);
    await daftar.batalkan(id);
    paket.progres.addError(const UnduhanDibatalkan());
    await paket.progres.close();
    expect(await proses, 'Unduhan peta dibatalkan.');
    expect(gunung().status, StatusPaket.tersedia);
  });

  test('Pembaruan yang gagal mempertahankan paket sebelumnya', () async {
    paket.region[id] = 7 << 20;
    await daftar.muatUlangStatus();
    final proses = daftar.unduh(id);
    paket.progres.addError(StateError('jaringan terputus'));
    await paket.progres.close();
    expect(await proses, isNotNull);
    expect(gunung().siapOffline, isTrue);
    expect(paket.region, contains(id));
  });

  test('Galat baca atau hapus mempertahankan status, region hilang menghapus tanda siap', () async {
    paket.region[id] = 7 << 20;
    await daftar.muatUlangStatus();
    paket.gagalHapus = true;
    expect(await daftar.hapus(id), isNotNull);
    paket.gagalBaca = true;
    await daftar.muatUlangStatus();
    expect(gunung().siapOffline, isTrue);
    paket.region.clear();
    paket.gagalBaca = false;
    await daftar.muatUlangStatus();
    expect(gunung().siapOffline, isFalse);
  });
}
