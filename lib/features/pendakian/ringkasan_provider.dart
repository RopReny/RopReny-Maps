import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/geo.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';

/// Data satu pendakian yang sudah selesai (layar 17).
class RingkasanPendakian {
  const RingkasanPendakian({
    required this.track,
    required this.titik,
    required this.waypoint,
    required this.namaGunung,
    required this.namaJalur,
  });

  final Track track;
  final List<TitikTrack> titik;
  final List<Waypoint> waypoint;
  final String namaGunung;
  final String namaJalur;

  Duration get totalWaktu => (track.selesai ?? DateTime.now()).difference(track.mulai);
  Duration get waktuBergerak => totalWaktu - Duration(seconds: track.jedaDetik);
  double get jarakKm => track.jarakM / 1000;

  /// km/j selama bergerak.
  double get kecepatanRata => waktuBergerak.inSeconds < 60 ? 0 : jarakKm / (waktuBergerak.inSeconds / 3600);

  /// Perkiraan energi (MET mendaki ≈ 7, berat 70 kg).
  int get kalori => (7 * 70 * waktuBergerak.inSeconds / 3600).round();

  List<LatLon> get jejak => [for (final t in titik) LatLon(t.lat, t.lon)];

  /// Profil elevasi (km, mdpl), maksimal ±120 titik.
  List<(double, double)> get profil {
    final hasil = <(double, double)>[];
    var km = 0.0;
    final langkah = (titik.length / 120).ceil().clamp(1, 1 << 20);
    for (var i = 0; i < titik.length; i++) {
      if (i > 0) km += Geo.jarak(LatLon(titik[i - 1].lat, titik[i - 1].lon), LatLon(titik[i].lat, titik[i].lon)) / 1000;
      final e = titik[i].elevasi;
      if (e != null && (i % langkah == 0 || i == titik.length - 1)) hasil.add((km, e));
    }
    return hasil;
  }
}

final ringkasanProvider = FutureProvider.family<RingkasanPendakian?, int>((ref, id) async {
  final db = ref.watch(databaseProvider);
  final track = await db.track(id);
  if (track == null) return null;
  final titik = await db.titikTrack(id);
  final waypoint = await db.waypointTrack(id);
  final gunung = track.gunungId == null ? null : ref.read(gunungProvider(track.gunungId!));
  final naik = track.jalurNaikId == null ? null : ref.read(jalurProvider(track.jalurNaikId!));
  final turun = track.jalurTurunId == null ? null : ref.read(jalurProvider(track.jalurTurunId!));
  final namaJalur = naik == null
      ? 'Rekaman bebas'
      : turun != null && turun.id != naik.id
      ? 'Naik ${naik.nama} (${naik.kode}) · Turun ${turun.nama} (${turun.kode})'
      : '${naik.namaLengkap} (Rute ${naik.kode})';
  return RingkasanPendakian(
    track: track,
    titik: titik,
    waypoint: waypoint,
    namaGunung: gunung?.nama ?? 'Pendakian',
    namaJalur: namaJalur,
  );
});

/// Riwayat pendakian selesai, terbaru dulu.
final riwayatProvider = StreamProvider<List<Track>>((ref) => ref.watch(databaseProvider).riwayat());
