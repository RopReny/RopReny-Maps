import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/geo.dart';
import '../../core/geo/matahari.dart';
import '../../data/providers.dart';
import '../cuaca/cuaca_service.dart';
import '../jalur/rencana_state.dart';
import 'navigasi_provider.dart';
import 'sensor_providers.dart';

/// Sumber jam "sekarang" (bisa di-override di test agar tampilan stabil).
final jamSekarangProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Terbit & terbenam hari ini di lokasi pendaki (atau puncak gunung rencana bila GPS belum ada).
final matahariProvider = Provider<({DateTime terbit, DateTime terbenam})?>((ref) {
  final sekarang = ref.watch(detakMenitProvider).value ?? ref.watch(jamSekarangProvider)();
  final posisi = ref.watch(posisiProvider.select((p) => p.value?.titik));
  final rencana = ref.watch(rencanaProvider);
  final lokasi =
      posisi ??
      (rencana == null ? null : ref.watch(gunungProvider(rencana.gunungId))?.pusat) ??
      ref.watch(gunungProvider(gunungAktifDefault))?.pusat;
  if (lokasi == null) return null;
  // Dibulatkan agar tidak dihitung ulang tiap fix GPS (selisih <1 menit untuk ±10 km).
  final kasar = LatLon((lokasi.lat * 10).round() / 10, (lokasi.lon * 10).round() / 10);
  return Matahari.hari(kasar, sekarang);
});

/// Jam batas putar balik yang diatur pendaki. Null = tidak diatur.
final putarBalikProvider = NotifierProvider<PutarBalikNotifier, TimeOfDay?>(PutarBalikNotifier.new);

class PutarBalikNotifier extends Notifier<TimeOfDay?> {
  static const _kunci = 'putarBalik.menit';

  @override
  TimeOfDay? build() {
    final m = ref.read(sharedPreferencesProvider).getInt(_kunci);
    return m == null ? null : TimeOfDay(hour: m ~/ 60, minute: m % 60);
  }

  void atur(TimeOfDay? t) {
    state = t;
    final prefs = ref.read(sharedPreferencesProvider);
    t == null ? prefs.remove(_kunci) : prefs.setInt(_kunci, t.hour * 60 + t.minute);
  }
}

/// Perkiraan lama turun (jam) dari jalur turun rencana: ±60% waktu naik terlama, minimal 2 jam.
final estimasiTurunProvider = Provider<Duration>((ref) {
  final rencana = ref.watch(rencanaProvider);
  final jalur = rencana == null ? null : ref.watch(jalurProvider(rencana.turunId));
  final angka = RegExp(r'\d+').allMatches(jalur?.waktu ?? '').map((m) => int.parse(m.group(0)!));
  final naikJam = angka.isEmpty ? 6 : angka.reduce((a, b) => a > b ? a : b);
  final menit = (naikJam * 60 * 0.6).round();
  return Duration(minutes: menit < 120 ? 120 : menit);
});

/// Saran jam putar balik: terbenam − estimasi turun − cadangan 1 jam.
final saranPutarBalikProvider = Provider<TimeOfDay?>((ref) {
  final m = ref.watch(matahariProvider);
  if (m == null) return null;
  final t = m.terbenam.subtract(ref.watch(estimasiTurunProvider)).subtract(const Duration(hours: 1));
  // Bulatkan ke bawah ke 15 menit agar mudah diingat.
  return TimeOfDay(hour: t.hour, minute: t.minute - t.minute % 15);
});

/// Sisa waktu terang sampai terbenam (negatif bila sudah gelap).
Duration sisaTerang(DateTime terbenam, [DateTime? sekarang]) => terbenam.difference(sekarang ?? DateTime.now());

String jamMenit(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String formatTimeOfDay(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
