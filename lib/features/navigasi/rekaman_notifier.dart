import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/geo.dart';
import '../../core/sensors/sensor_services.dart';
import '../../data/db/database.dart';
import 'sensor_providers.dart';
import '../../data/providers.dart';

enum StatusRekam { idle, merekam, jeda }

class RekamanState {
  const RekamanState({
    this.status = StatusRekam.idle,
    this.trackId,
    this.mulai,
    this.jeda = Duration.zero,
    this.jedaSejak,
    this.jarakM = 0,
    this.naikM = 0,
    this.turunM = 0,
    this.elevasiMaks,
    this.terakhir,
    this.jejak = const [],
    this.sudahPuncak = false,
    this.jumlahPeringatan = 0,
  });

  final StatusRekam status;
  final int? trackId;
  final DateTime? mulai;
  final Duration jeda;
  final DateTime? jedaSejak;
  final double jarakM;
  final double naikM;
  final double turunM;
  final double? elevasiMaks;
  final PosisiGps? terakhir;

  /// Jejak yang sudah direkam (untuk digambar di peta & backtrack).
  final List<LatLon> jejak;

  /// true setelah pendaki mencapai puncak → navigasi beralih ke jalur turun.
  final bool sudahPuncak;
  final int jumlahPeringatan;

  bool get aktif => status != StatusRekam.idle;

  Duration get durasi {
    if (mulai == null) return Duration.zero;
    final sekarang = DateTime.now();
    final jedaBerjalan = jedaSejak == null ? Duration.zero : sekarang.difference(jedaSejak!);
    return sekarang.difference(mulai!) - jeda - jedaBerjalan;
  }

  /// Kecepatan rata-rata bergerak (m/s).
  double get kecepatanRata {
    final d = durasi.inSeconds;
    return d < 60 ? 0 : jarakM / d;
  }

  RekamanState copyWith({
    StatusRekam? status,
    Duration? jeda,
    DateTime? Function()? jedaSejak,
    double? jarakM,
    double? naikM,
    double? turunM,
    double? elevasiMaks,
    PosisiGps? terakhir,
    List<LatLon>? jejak,
    bool? sudahPuncak,
    int? jumlahPeringatan,
  }) => RekamanState(
    status: status ?? this.status,
    trackId: trackId,
    mulai: mulai,
    jeda: jeda ?? this.jeda,
    jedaSejak: jedaSejak == null ? this.jedaSejak : jedaSejak(),
    jarakM: jarakM ?? this.jarakM,
    naikM: naikM ?? this.naikM,
    turunM: turunM ?? this.turunM,
    elevasiMaks: elevasiMaks ?? this.elevasiMaks,
    terakhir: terakhir ?? this.terakhir,
    jejak: jejak ?? this.jejak,
    sudahPuncak: sudahPuncak ?? this.sudahPuncak,
    jumlahPeringatan: jumlahPeringatan ?? this.jumlahPeringatan,
  );
}

/// Garis jejak untuk digambar di peta: titik yang tersimpan + ekor ke posisi terkini selama merekam,
/// sehingga garis selalu tersambung sampai titik posisi pendaki (tidak menunggu titik berikutnya tersimpan).
List<LatLon> garisJejakLangsung(List<LatLon> jejak, LatLon? posisi, {required bool merekam}) {
  if (!merekam || posisi == null || jejak.isEmpty) return jejak;
  if (Geo.jarak(jejak.last, posisi) < 0.5) return jejak;
  return [...jejak, posisi];
}

final rekamanProvider = NotifierProvider<RekamanNotifier, RekamanState>(RekamanNotifier.new);

/// Rekam jejak: menyaring titik GPS, menghitung statistik, menulis ke SQLite bertahap.
class RekamanNotifier extends Notifier<RekamanState> {
  /// Titik dengan akurasi lebih buruk dari ini tidak dihitung ke jarak/statistik.
  static const akurasiMaks = 35.0;

  /// Batas akurasi agar titik tetap digambar di garis jejak (GPS lemah, mis. di bawah pohon rapat
  /// atau di dalam ruangan). Garis tetap mengikuti, hanya jaraknya tidak dihitung.
  static const akurasiGarisMaks = 120.0;

  /// Kecepatan di atas ini (m/s) dianggap lompatan GPS, bukan langkah kaki.
  static const kecepatanMaks = 5.0;

  /// Ambang histeresis ketinggian agar derau GPS tidak menambah "naik".
  static const histeresisM = 3.0;

  /// Jarak minimum dari titik jejak terakhir sebelum titik baru ditambahkan: cukup kecil agar
  /// garis tampak mengikuti langkah, cukup besar agar getaran GPS saat diam tidak menjadi coretan.
  static double ambangJejak(double akurasi) => (akurasi * 0.4).clamp(2.0, 6.0);

  double? _elevRef;
  LatLon? _puncak;

  AppDatabase get _db => ref.read(databaseProvider);

  @override
  RekamanState build() {
    ref.listen(posisiProvider, (_, next) {
      final p = next.value;
      if (p != null) _terima(p);
    });
    Future.microtask(_pulihkan);
    return const RekamanState();
  }

  /// Track yang belum selesai (aplikasi tertutup paksa) dipulihkan dalam status jeda.
  Future<void> _pulihkan() async {
    final t = await _db.trackBerjalan();
    if (t == null || state.aktif) return;
    final titik = await _db.titikTrack(t.id);
    state = RekamanState(
      status: StatusRekam.jeda,
      trackId: t.id,
      mulai: t.mulai,
      jeda: Duration(seconds: t.jedaDetik),
      jedaSejak: titik.isEmpty ? DateTime.now() : titik.last.waktu,
      jarakM: t.jarakM,
      naikM: t.naikM,
      turunM: t.turunM,
      elevasiMaks: t.elevasiMaks,
      jejak: [for (final p in titik) LatLon(p.lat, p.lon)],
      jumlahPeringatan: t.jumlahPeringatan,
    );
  }

  Future<void> mulai({String? gunungId, String? jalurNaikId, String? jalurTurunId, LatLon? puncak}) async {
    if (state.aktif) return;
    _puncak = puncak;
    _elevRef = null;
    final id = await _db.mulaiTrack(gunungId: gunungId, jalurNaikId: jalurNaikId, jalurTurunId: jalurTurunId);
    state = RekamanState(status: StatusRekam.merekam, trackId: id, mulai: DateTime.now());
    ref.read(modeLatarProvider.notifier).atur(true);
    // Garis langsung berawal dari posisi saat ini, tanpa menunggu fix GPS berikutnya.
    final kini = ref.read(posisiProvider).value;
    if (kini != null) _terima(kini);
  }

  void jeda() {
    if (state.status != StatusRekam.merekam) return;
    state = state.copyWith(status: StatusRekam.jeda, jedaSejak: () => DateTime.now());
    ref.read(modeLatarProvider.notifier).atur(false);
  }

  void lanjut() {
    if (state.status != StatusRekam.jeda) return;
    final tambahan = state.jedaSejak == null ? Duration.zero : DateTime.now().difference(state.jedaSejak!);
    state = state.copyWith(status: StatusRekam.merekam, jeda: state.jeda + tambahan, jedaSejak: () => null);
    ref.read(modeLatarProvider.notifier).atur(true);
  }

  void catatPeringatan() => state = state.copyWith(jumlahPeringatan: state.jumlahPeringatan + 1);

  /// Menyelesaikan rekaman dan mengembalikan id track untuk layar Ringkasan.
  Future<int?> selesai() async {
    final id = state.trackId;
    if (id == null) return null;
    if (state.status == StatusRekam.jeda) lanjut();
    await _simpanStatistik();
    await _db.selesaiTrack(id);
    state = const RekamanState();
    ref.read(modeLatarProvider.notifier).atur(false);
    return id;
  }

  void _terima(PosisiGps p) {
    if (state.status != StatusRekam.merekam || state.trackId == null) return;
    if (p.akurasi > akurasiGarisMaks) return;
    final lemah = p.akurasi > akurasiMaks;

    final sebelum = state.terakhir;
    if (sebelum != null) {
      final detik = p.waktu.difference(sebelum.waktu).inMilliseconds / 1000;
      if (detik > 0 && Geo.jarak(sebelum.titik, p.titik) / detik > kecepatanMaks) return; // lompatan GPS
    }
    // Bandingkan dengan titik jejak terakhir (bukan fix sebelumnya): langkah pelan yang tiap fix-nya
    // kecil tetap terkumpul, sehingga garis jejak terus tersambung mengikuti pendaki.
    final jangkar = state.jejak.isEmpty ? null : state.jejak.last;
    final dariJangkar = jangkar == null ? 0.0 : Geo.jarak(jangkar, p.titik);
    final tambahTitik = jangkar == null || dariJangkar >= ambangJejak(p.akurasi);
    final tambahJarak = jangkar != null && tambahTitik && !lemah ? dariJangkar : 0.0;

    final elev = ref.read(ketinggianProvider).meter ?? p.elevasi;
    var naik = state.naikM, turun = state.turunM;
    // GPS lemah: hanya untuk garis; ketinggian, naik/turun & deteksi puncak menunggu sinyal bagus.
    if (elev != null && !lemah) {
      _elevRef ??= elev;
      if (elev - _elevRef! >= histeresisM) {
        naik += elev - _elevRef!;
        _elevRef = elev;
      } else if (_elevRef! - elev >= histeresisM) {
        turun += _elevRef! - elev;
        _elevRef = elev;
      }
    }

    final sampai = !lemah && _puncak != null && Geo.jarak(p.titik, _puncak!) < 80;
    state = state.copyWith(
      terakhir: p,
      jarakM: state.jarakM + tambahJarak,
      naikM: naik,
      turunM: turun,
      elevasiMaks: elev == null || lemah
          ? null
          : (state.elevasiMaks == null || elev > state.elevasiMaks! ? elev : null),
      jejak: tambahTitik ? [...state.jejak, p.titik] : state.jejak,
      sudahPuncak: state.sudahPuncak || sampai,
    );

    unawaited(
      _db.tambahTitik(
        TitikTracksCompanion.insert(
          trackId: state.trackId!,
          lat: p.titik.lat,
          lon: p.titik.lon,
          elevasi: Value(elev),
          akurasi: p.akurasi,
          waktu: p.waktu,
        ),
      ),
    );
    unawaited(_simpanStatistik());
  }

  Future<void> _simpanStatistik() async {
    final id = state.trackId;
    if (id == null) return;
    await _db.perbaruiStatistik(
      id,
      jarakM: state.jarakM,
      naikM: state.naikM,
      turunM: state.turunM,
      elevasiMaks: state.elevasiMaks,
      jedaDetik: state.jeda.inSeconds,
      jumlahPeringatan: state.jumlahPeringatan,
    );
  }
}
