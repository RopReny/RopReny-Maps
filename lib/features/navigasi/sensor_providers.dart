import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/geo.dart';
import '../../core/sensors/sensor_services.dart';
import '../profil/pengaturan_state.dart';

final lokasiServiceProvider = Provider<LokasiService>((ref) => const GeolocatorLokasiService());
final kompasServiceProvider = Provider<KompasService>((ref) => const FlutterCompassService());
final barometerServiceProvider = Provider<BarometerService>((ref) => const SensorsPlusBarometerService());

/// Status izin lokasi; diperbarui setelah pengguna memberi izin.
final izinLokasiProvider = AsyncNotifierProvider<IzinLokasiNotifier, StatusIzinLokasi>(IzinLokasiNotifier.new);

class IzinLokasiNotifier extends AsyncNotifier<StatusIzinLokasi> {
  @override
  Future<StatusIzinLokasi> build() => ref.read(lokasiServiceProvider).status();

  Future<StatusIzinLokasi> minta() async {
    final s = await ref.read(lokasiServiceProvider).mintaIzin();
    state = AsyncData(s);
    return s;
  }

  Future<void> periksaUlang() async => state = AsyncData(await ref.read(lokasiServiceProvider).status());
}

/// true saat merekam: GPS berjalan sebagai foreground service (tetap hidup saat layar mati).
final modeLatarProvider = NotifierProvider<ModeLatarNotifier, bool>(ModeLatarNotifier.new);

class ModeLatarNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void atur(bool v) => state = v;
}

/// true saat aplikasi terlihat di layar. Saat diminimalkan, GPS & sensor dihentikan
/// kecuali sedang merekam jejak (mode latar) — agar tidak melacak lokasi diam-diam & boros baterai.
final appTerlihatProvider = NotifierProvider<AppTerlihatNotifier, bool>(AppTerlihatNotifier.new);

class AppTerlihatNotifier extends Notifier<bool> {
  @override
  bool build() {
    final siklus = AppLifecycleListener(
      onStateChange: (s) => state = s == AppLifecycleState.resumed || s == AppLifecycleState.inactive,
    );
    ref.onDispose(siklus.dispose);
    return true;
  }
}

/// Sensor boleh berjalan: aplikasi terlihat, atau sedang merekam di latar.
final sensorAktifProvider = Provider<bool>((ref) => ref.watch(appTerlihatProvider) || ref.watch(modeLatarProvider));

/// Interval GPS adaptif sesuai pengaturan (PRD: hemat baterai).
final setelanGpsProvider = Provider<SetelanGps>((ref) {
  final interval = ref.watch(pengaturanProvider.select((p) => p.interval));
  final latar = ref.watch(modeLatarProvider);
  return SetelanGps(intervalDetik: interval.detik, jarakMinM: interval.meter, latar: latar);
});

/// Aliran posisi GPS. Kosong bila izin belum diberikan.
final posisiProvider = StreamProvider<PosisiGps>((ref) async* {
  final izin = await ref.watch(izinLokasiProvider.future);
  if (izin != StatusIzinLokasi.diizinkan) return;
  if (!ref.watch(sensorAktifProvider)) return;
  final service = ref.watch(lokasiServiceProvider);
  final terakhir = await service.terakhir();
  if (terakhir != null) yield terakhir;
  yield* service.aliran(ref.watch(setelanGpsProvider));
});

/// Arah hadap dari magnetometer (derajat), null bila tidak tersedia.
final arahProvider = StreamProvider<double?>(
  (ref) => ref.watch(appTerlihatProvider) ? ref.watch(kompasServiceProvider).arah() : const Stream.empty(),
);

/// Tekanan udara (hPa), null bila ponsel tidak punya barometer.
final tekananProvider = StreamProvider<double?>(
  (ref) => ref.watch(sensorAktifProvider) ? ref.watch(barometerServiceProvider).tekanan() : const Stream.empty(),
);

/// Ketinggian terbaik yang tersedia: barometer yang dikalibrasi ke GPS, atau GPS saja.
final ketinggianProvider = NotifierProvider<KetinggianNotifier, ({double? meter, String sumber})>(
  KetinggianNotifier.new,
);

class KetinggianNotifier extends Notifier<({double? meter, String sumber})> {
  double? _offset;
  double? _tekanan;
  double? _gps;

  @override
  ({double? meter, String sumber}) build() {
    ref.listen(tekananProvider, (_, n) {
      _tekanan = n.value;
      _hitung();
    });
    ref.listen(posisiProvider, (_, n) {
      final p = n.value;
      if (p?.elevasi != null && p!.akurasi < 25) {
        _gps = p.elevasi;
        // Kalibrasi barometer ke GPS saat akurasi baik (sekali, lalu pakai barometer yang lebih halus).
        if (_offset == null && _tekanan != null) _offset = _gps! - Geo.ketinggianBarometrik(_tekanan!);
      }
      _hitung();
    });
    return (meter: null, sumber: '-');
  }

  void _hitung() {
    if (_tekanan != null) {
      final baro = Geo.ketinggianBarometrik(_tekanan!);
      state = (meter: baro + (_offset ?? 0), sumber: _offset == null ? 'Barometer (ISA)' : 'Barometer + GPS');
    } else if (_gps != null) {
      state = (meter: _gps, sumber: 'GPS');
    }
  }
}
