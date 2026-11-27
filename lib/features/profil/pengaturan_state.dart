import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/koordinat.dart';
import '../../data/providers.dart';

/// Interval GPS. Angka di label harus sama dengan [detik]/[meter] yang benar-benar dipakai GPS.
enum IntervalGps {
  hemat(5, 3, 'Hemat baterai'),
  presisi(2, 1, 'Presisi tinggi'),
  ultra(30, 15, 'Super hemat');

  const IntervalGps(this.detik, this.meter, this.nama);

  final int detik;
  final int meter;
  final String nama;

  String get label => '$nama · $detik dtk / $meter m';
}

/// Pengaturan navigasi (layar 19), disimpan di SharedPreferences.
class Pengaturan {
  const Pengaturan({
    this.peringatanKeluarJalur = true,
    this.ambangKeluarJalurM = 50,
    this.peringatanPercabangan = true,
    this.jarakPercabanganM = 200,
    this.interval = IntervalGps.hemat,
    this.format = FormatKoordinat.dms,
  });

  final bool peringatanKeluarJalur;

  /// 20–100 m, default 50 m (PRD).
  final int ambangKeluarJalurM;
  final bool peringatanPercabangan;
  final int jarakPercabanganM;
  final IntervalGps interval;
  final FormatKoordinat format;

  Pengaturan copyWith({
    bool? peringatanKeluarJalur,
    int? ambangKeluarJalurM,
    bool? peringatanPercabangan,
    IntervalGps? interval,
    FormatKoordinat? format,
  }) => Pengaturan(
    peringatanKeluarJalur: peringatanKeluarJalur ?? this.peringatanKeluarJalur,
    ambangKeluarJalurM: ambangKeluarJalurM ?? this.ambangKeluarJalurM,
    peringatanPercabangan: peringatanPercabangan ?? this.peringatanPercabangan,
    jarakPercabanganM: jarakPercabanganM,
    interval: interval ?? this.interval,
    format: format ?? this.format,
  );
}

final pengaturanProvider = NotifierProvider<PengaturanNotifier, Pengaturan>(PengaturanNotifier.new);

class PengaturanNotifier extends Notifier<Pengaturan> {
  static const _p = 'pengaturan.';

  @override
  Pengaturan build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return Pengaturan(
      peringatanKeluarJalur: prefs.getBool('${_p}keluarJalur') ?? true,
      ambangKeluarJalurM: prefs.getInt('${_p}ambang') ?? 50,
      peringatanPercabangan: prefs.getBool('${_p}percabangan') ?? true,
      interval: IntervalGps.values[prefs.getInt('${_p}interval') ?? 0],
      format: FormatKoordinat.values[prefs.getInt('${_p}format') ?? 0],
    );
  }

  Future<void> simpan(Pengaturan p) async {
    state = p;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool('${_p}keluarJalur', p.peringatanKeluarJalur);
    await prefs.setInt('${_p}ambang', p.ambangKeluarJalurM);
    await prefs.setBool('${_p}percabangan', p.peringatanPercabangan);
    await prefs.setInt('${_p}interval', p.interval.index);
    await prefs.setInt('${_p}format', p.format.index);
  }
}
