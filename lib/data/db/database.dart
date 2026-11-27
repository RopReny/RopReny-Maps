import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// Status sinkronisasi pola offline-first: data dibuat lokal, dikirim saat online.
abstract final class StatusSinkron {
  static const pending = 'pending';
  static const synced = 'synced';
  static const failed = 'failed';
}

/// Satu sesi rekam jejak pendakian.
class Tracks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get gunungId => text().nullable()();
  TextColumn get jalurNaikId => text().nullable()();
  TextColumn get jalurTurunId => text().nullable()();
  DateTimeColumn get mulai => dateTime()();
  DateTimeColumn get selesai => dateTime().nullable()();

  /// Total waktu dijeda (detik), untuk menghitung waktu bergerak.
  IntColumn get jedaDetik => integer().withDefault(const Constant(0))();
  RealColumn get jarakM => real().withDefault(const Constant(0))();
  RealColumn get naikM => real().withDefault(const Constant(0))();
  RealColumn get turunM => real().withDefault(const Constant(0))();
  RealColumn get elevasiMaks => real().nullable()();
  IntColumn get jumlahPeringatan => integer().withDefault(const Constant(0))();
  TextColumn get statusSinkron => text().withDefault(const Constant(StatusSinkron.pending))();
}

/// Titik GPS dari sebuah track, ditulis bertahap agar tidak hilang bila aplikasi tertutup paksa.
class TitikTracks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get trackId => integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  RealColumn get lat => real()();
  RealColumn get lon => real()();
  RealColumn get elevasi => real().nullable()();
  RealColumn get akurasi => real()();
  DateTimeColumn get waktu => dateTime()();
}

/// Titik penting yang ditandai pengguna.
class Waypoints extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get trackId => integer().nullable().references(Tracks, #id, onDelete: KeyAction.setNull)();

  /// Gunung tempat titik ditandai; titik hanya tampil di peta gunung ini. Null = data lama (versi ≤ 2).
  TextColumn get gunungId => text().nullable()();
  TextColumn get nama => text()();
  TextColumn get kategori => text()();
  TextColumn get catatan => text().withDefault(const Constant(''))();
  RealColumn get lat => real()();
  RealColumn get lon => real()();
  RealColumn get elevasi => real().nullable()();
  TextColumn get fotoPath => text().nullable()();
  DateTimeColumn get dibuat => dateTime()();
  TextColumn get statusSinkron => text().withDefault(const Constant(StatusSinkron.pending))();
}

/// Jalur hasil impor GPX (dianggap terverifikasi oleh pengguna).
class JalurImpor extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Jalur bawaan yang geometrinya digantikan GPX ini (mis. "lembanna").
  TextColumn get jalurId => text()();
  TextColumn get nama => text()();

  /// Koordinat "lat,lon,ele;lat,lon,ele;..." (ele boleh kosong).
  TextColumn get titik => text()();
  DateTimeColumn get dibuat => dateTime()();
}

/// Jalur baru buatan pengguna (dari GPX/KML atau rekaman sendiri) untuk gunung mana pun.
class JalurPengguna extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get gunungId => text()();
  TextColumn get nama => text()();

  /// Garis basecamp → puncak: "lat,lon,ele;lat,lon,ele;..." (ele boleh kosong).
  TextColumn get titik => text()();

  /// Titik penting (pos, sumber air, ...) sebagai JSON: [{"nama","jenis","lat","lon","ele"}].
  TextColumn get pos => text().withDefault(const Constant('[]'))();

  /// Asal data, mis. "GPX: merbabu_selo.gpx" atau "Rekaman 12 Nov 2026".
  TextColumn get sumber => text()();
  DateTimeColumn get dibuat => dateTime()();
}

@DriftDatabase(tables: [Tracks, TitikTracks, Waypoints, JalurImpor, JalurPengguna])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'ropreny_maps'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, dari, ke) async {
      if (dari < 2) await m.createTable(jalurPengguna);
      if (dari < 3) {
        await m.addColumn(waypoints, waypoints.gunungId);
        // Titik lama dari rekaman: ambil gunung dari rekamannya.
        await customStatement(
          'UPDATE waypoints SET gunung_id = (SELECT gunung_id FROM tracks WHERE tracks.id = waypoints.track_id) '
          'WHERE track_id IS NOT NULL',
        );
      }
    },
    beforeOpen: (details) async => customStatement('PRAGMA foreign_keys = ON'),
  );

  // ── Track ──────────────────────────────────────────────────────────

  Future<int> mulaiTrack({String? gunungId, String? jalurNaikId, String? jalurTurunId}) => into(tracks).insert(
    TracksCompanion.insert(
      gunungId: Value(gunungId),
      jalurNaikId: Value(jalurNaikId),
      jalurTurunId: Value(jalurTurunId),
      mulai: DateTime.now(),
    ),
  );

  Future<void> tambahTitik(TitikTracksCompanion titik) => into(titikTracks).insert(titik);

  Future<void> perbaruiStatistik(
    int id, {
    required double jarakM,
    required double naikM,
    required double turunM,
    double? elevasiMaks,
    int? jedaDetik,
    int? jumlahPeringatan,
  }) => (update(tracks)..where((t) => t.id.equals(id))).write(
    TracksCompanion(
      jarakM: Value(jarakM),
      naikM: Value(naikM),
      turunM: Value(turunM),
      elevasiMaks: Value(elevasiMaks),
      jedaDetik: jedaDetik == null ? const Value.absent() : Value(jedaDetik),
      jumlahPeringatan: jumlahPeringatan == null ? const Value.absent() : Value(jumlahPeringatan),
    ),
  );

  Future<void> selesaiTrack(int id) =>
      (update(tracks)..where((t) => t.id.equals(id))).write(TracksCompanion(selesai: Value(DateTime.now())));

  Future<Track?> track(int id) => (select(tracks)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// Track yang belum diselesaikan (mis. aplikasi tertutup saat merekam).
  Future<Track?> trackBerjalan() =>
      (select(tracks)
            ..where((t) => t.selesai.isNull())
            ..orderBy([(t) => OrderingTerm.desc(t.mulai)])
            ..limit(1))
          .getSingleOrNull();

  Stream<List<Track>> riwayat() =>
      (select(tracks)
            ..where((t) => t.selesai.isNotNull())
            ..orderBy([(t) => OrderingTerm.desc(t.mulai)]))
          .watch();

  Future<List<TitikTrack>> titikTrack(int trackId) =>
      (select(titikTracks)
            ..where((t) => t.trackId.equals(trackId))
            ..orderBy([(t) => OrderingTerm.asc(t.waktu)]))
          .get();

  Future<void> hapusTrack(int id) => (delete(tracks)..where((t) => t.id.equals(id))).go();

  // ── Waypoint ───────────────────────────────────────────────────────

  Future<int> simpanWaypoint(WaypointsCompanion w) => into(waypoints).insert(w);

  Stream<List<Waypoint>> semuaWaypoint() => (select(waypoints)..orderBy([(w) => OrderingTerm.desc(w.dibuat)])).watch();

  Future<void> hapusWaypoint(int id) => (delete(waypoints)..where((w) => w.id.equals(id))).go();

  Future<List<Waypoint>> waypointTrack(int trackId) =>
      (select(waypoints)..where((w) => w.trackId.equals(trackId))).get();

  // ── Jalur impor ────────────────────────────────────────────────────

  Future<int> simpanJalurImpor(JalurImporCompanion j) => into(jalurImpor).insert(j);

  Stream<List<JalurImporData>> semuaJalurImpor() =>
      (select(jalurImpor)..orderBy([(j) => OrderingTerm.desc(j.dibuat)])).watch();

  Future<void> hapusJalurImpor(int id) => (delete(jalurImpor)..where((j) => j.id.equals(id))).go();

  // ── Jalur buatan pengguna ──────────────────────────────────────────

  Future<int> simpanJalurPengguna(JalurPenggunaCompanion j) => into(jalurPengguna).insert(j);

  Stream<List<JalurPenggunaData>> semuaJalurPengguna() =>
      (select(jalurPengguna)..orderBy([(j) => OrderingTerm.asc(j.dibuat)])).watch();

  Future<void> perbaruiPosJalurPengguna(int id, String posJson) =>
      (update(jalurPengguna)..where((j) => j.id.equals(id))).write(JalurPenggunaCompanion(pos: Value(posJson)));

  /// Ganti garis jalur (jalur di lapangan berubah) beserta titik penting yang masih berlaku.
  Future<void> perbaruiGarisJalurPengguna(
    int id, {
    required String titik,
    required String pos,
    required String sumber,
  }) => (update(jalurPengguna)..where((j) => j.id.equals(id))).write(
    JalurPenggunaCompanion(titik: Value(titik), pos: Value(pos), sumber: Value(sumber)),
  );

  Future<void> hapusJalurPengguna(int id) => (delete(jalurPengguna)..where((j) => j.id.equals(id))).go();
}
