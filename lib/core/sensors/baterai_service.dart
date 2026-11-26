import 'dart:async';

import 'package:battery_plus/battery_plus.dart';

/// Pembacaan baterai mentah dari perangkat.
typedef BacaanBaterai = ({int level, bool mengisi});

abstract interface class BateraiService {
  /// Level baterai saat ini, lalu diperbarui tiap menit & saat status pengisian berubah.
  Stream<BacaanBaterai> aliran();
}

class BatteryPlusService implements BateraiService {
  const BatteryPlusService();

  @override
  Stream<BacaanBaterai> aliran() {
    final baterai = Battery();
    Timer? timer;
    StreamSubscription<BatteryState>? status;
    late final StreamController<BacaanBaterai> ctrl;

    Future<void> kirim() async {
      try {
        final level = await baterai.batteryLevel;
        final s = await baterai.batteryState;
        if (!ctrl.isClosed) ctrl.add((level: level, mengisi: s == BatteryState.charging || s == BatteryState.full));
      } catch (_) {
        // Perangkat tanpa info baterai (emulator/desktop): abaikan.
      }
    }

    ctrl = StreamController<BacaanBaterai>(
      onListen: () {
        kirim();
        timer = Timer.periodic(const Duration(minutes: 1), (_) => kirim());
        status = baterai.onBatteryStateChanged.listen((_) => kirim());
      },
      onCancel: () {
        timer?.cancel();
        status?.cancel();
      },
    );
    return ctrl.stream;
  }
}
