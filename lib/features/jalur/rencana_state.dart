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
    // Memilih jalur mengakhiri mode "peta gunung tanpa jalur".
    ref.read(gunungPetaProvider.notifier).hapus();
    ref.read(sharedPreferencesProvider).setStringList(_kunci, [r.gunungId, r.naikId, r.turunId]);
  }

  void hapus() {
    state = null;
    ref.read(sharedPreferencesProvider).remove(_kunci);
  }
}

/// Gunung yang dipilih (dibuka) tetapi jalurnya belum dipilih — mis. Latimojong saat rencana masih
/// Bawakaraeng. Peta, Jalur, Cuaca & Darurat mengikuti gunung ini; jejak bisa direkam untuk dijadikan jalur.
/// Mengalahkan [rencanaProvider] sampai pendaki memilih jalur (atau kembali ke rencananya).
final gunungPetaProvider = NotifierProvider<GunungPetaNotifier, String?>(GunungPetaNotifier.new);

class GunungPetaNotifier extends Notifier<String?> {
  static const _kunci = 'peta.gunung';

  @override
  String? build() => ref.read(sharedPreferencesProvider).getString(_kunci);

  void atur(String gunungId) {
    state = gunungId;
    ref.read(sharedPreferencesProvider).setString(_kunci, gunungId);
  }

  void hapus() {
    if (state == null) return;
    state = null;
    ref.read(sharedPreferencesProvider).remove(_kunci);
  }
}

/// Gunung yang ditampilkan di tab Peta: mode tanpa jalur → rencana → bawaan.
final gunungDiPetaProvider = Provider<String?>(
  (ref) => ref.watch(gunungPetaProvider) ?? ref.watch(rencanaProvider)?.gunungId,
);
