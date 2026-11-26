import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';

/// Rencana pendakian aktif: jalur naik dan jalur turun (bisa berbeda).
class RencanaPendakian {
  const RencanaPendakian({required this.gunungId, required this.naikId, required this.turunId});

  final String gunungId;
  final String naikId;
  final String turunId;

  bool get lintasJalur => naikId != turunId;

  RencanaPendakian copyWith({String? naikId, String? turunId}) =>
      RencanaPendakian(gunungId: gunungId, naikId: naikId ?? this.naikId, turunId: turunId ?? this.turunId);
}

final rencanaProvider = NotifierProvider<RencanaNotifier, RencanaPendakian?>(RencanaNotifier.new);

/// Jalur yang dipilih pendaki. Null sampai pendaki memilih jalur sendiri — aplikasi tidak
/// memilihkan jalur secara diam-diam. Disimpan agar tetap ada setelah aplikasi ditutup.
class RencanaNotifier extends Notifier<RencanaPendakian?> {
  static const _kunci = 'rencana';

  @override
  RencanaPendakian? build() {
    final v = ref.read(sharedPreferencesProvider).getStringList(_kunci);
    if (v == null || v.length != 3) return null;
    return RencanaPendakian(gunungId: v[0], naikId: v[1], turunId: v[2]);
  }

  void atur(RencanaPendakian r) {
    state = r;
    ref.read(sharedPreferencesProvider).setStringList(_kunci, [r.gunungId, r.naikId, r.turunId]);
  }

  void hapus() {
    state = null;
    ref.read(sharedPreferencesProvider).remove(_kunci);
  }
}
