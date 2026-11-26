import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/sensors/baterai_service.dart';

final bateraiServiceProvider = Provider<BateraiService>((ref) => const BatteryPlusService());

/// Info baterai untuk ditampilkan: level, sedang mengisi, dan perkiraan sisa waktu pakai.
class InfoBaterai {
  const InfoBaterai({required this.level, required this.mengisi, this.sisa});

  final int level;
  final bool mengisi;

  /// Perkiraan sisa waktu dengan pemakaian seperti sekarang. Null bila data belum cukup.
  final Duration? sisa;

  bool get lemah => !mengisi && level <= 30;
  bool get kritis => !mengisi && level <= 15;
}

final bateraiProvider = NotifierProvider<BateraiNotifier, InfoBaterai?>(BateraiNotifier.new);

/// Memperkirakan sisa waktu dari laju turunnya baterai (bukan angka pabrik), karena pemakaian
/// GPS + layar di gunung sangat berbeda dari pemakaian harian.
class BateraiNotifier extends Notifier<InfoBaterai?> {
  /// Riwayat (waktu, level) sejak terakhir dicabut dari pengisi daya.
  final _riwayat = <(DateTime, int)>[];

  /// Data minimal sebelum memperkirakan: rentang 10 menit dan turun ≥ 1%.
  static const _rentangMin = Duration(minutes: 10);

  @override
  InfoBaterai? build() {
    final sub = ref.watch(bateraiServiceProvider).aliran().listen(_terima);
    ref.onDispose(sub.cancel);
    return null;
  }

  void _terima(BacaanBaterai b) {
    final sekarang = DateTime.now();
    if (b.mengisi) {
      _riwayat.clear();
    } else {
      _riwayat.add((sekarang, b.level));
      // Simpan 3 jam terakhir saja agar mengikuti pola pemakaian terbaru.
      _riwayat.removeWhere((r) => sekarang.difference(r.$1) > const Duration(hours: 3));
    }
    state = InfoBaterai(level: b.level, mengisi: b.mengisi, sisa: b.mengisi ? null : _perkiraan(b.level));
  }

  /// Untuk test: isi riwayat pembacaan lalu hitung ulang keadaan dari pembacaan terakhir.
  @visibleForTesting
  void debugIsiRiwayat(List<(DateTime, int)> riwayat) {
    _riwayat
      ..clear()
      ..addAll(riwayat);
    final level = riwayat.last.$2;
    state = InfoBaterai(level: level, mengisi: false, sisa: _perkiraan(level));
  }

  Duration? _perkiraan(int level) {
    if (_riwayat.length < 2) return null;
    final (t0, l0) = _riwayat.first;
    final (t1, l1) = _riwayat.last;
    final rentang = t1.difference(t0);
    final turun = l0 - l1;
    if (rentang < _rentangMin || turun < 1) return null;
    final menitPerPersen = rentang.inSeconds / 60 / turun;
    return Duration(minutes: (level * menitPerPersen).round());
  }
}
