import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ropreny_maps/data/providers.dart';
import 'package:ropreny_maps/features/cuaca/cuaca_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(ProviderContainer, void Function(bool))> buat() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var online = true;
    final asli = httpUji();
    final client = MockClient((req) async {
      if (!online) throw http.ClientException('tanpa sinyal');
      return asli.get(req.url);
    });
    final db = databaseUji();
    addTearDown(db.close);
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        httpClientProvider.overrideWithValue(client),
        intervalCuacaProvider.overrideWithValue(null),
      ],
    );
    addTearDown(c.dispose);
    return (c, (bool v) => online = v);
  }

  test('Tanpa cache: data langsung diambil saat dibuka', () async {
    final (c, _) = await buat();
    final sub = c.listen(cuacaProvider('bawakaraeng'), (_, _) {});
    addTearDown(sub.close);
    await c.read(cuacaProvider('bawakaraeng').future);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final data = c.read(cuacaProvider('bawakaraeng')).value!;
    expect(data.puncak.suhu, 11);
    expect(data.offline, isFalse);
    expect(data.memuat, isFalse);
  });

  test('Gagal memperbarui: data lama tetap tampil & ditandai offline', () async {
    final (c, setOnline) = await buat();
    final sub = c.listen(cuacaProvider('bawakaraeng'), (_, _) {});
    addTearDown(sub.close);
    final n = c.read(cuacaProvider('bawakaraeng').notifier);
    expect(await n.perbarui(), isNull);

    setOnline(false);
    expect(await n.perbarui(), isNotNull);
    final data = c.read(cuacaProvider('bawakaraeng')).value!;
    expect(data.offline, isTrue);
    expect(data.puncak.suhu, 11);

    setOnline(true);
    expect(await n.perbarui(), isNull);
    expect(c.read(cuacaProvider('bawakaraeng')).value!.offline, isFalse);
  });
}
