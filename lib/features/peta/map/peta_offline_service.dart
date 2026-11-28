import '../../../data/models/gunung.dart';

/// Radius area paket peta di sekitar pusat gunung (derajat, ≈ 13 km).
const radiusPaketDerajat = 0.065;

/// Zoom paket peta Standar (topografi vektor); di atas zoom 14 tile di-overzoom tanpa unduhan tambahan.
const zoomMinPaket = 9.0;
const zoomMaksPaket = 14.0;

class ProgresUnduh {
  const ProgresUnduh(this.progres, this.bytes);

  /// 0–1
  final double progres;
  final int bytes;
}

/// Paket peta Standar offline per gunung.
abstract interface class PetaOfflineService {
  bool get didukung;

  /// gunungId → ukuran paket tersimpan (byte; 0 bila tidak diketahui).
  Future<Map<String, int>> daftar();

  Stream<ProgresUnduh> unduh(Gunung g);

  Future<void> hapus(String gunungId);

  /// Hentikan unduhan yang sedang berjalan; [unduh] lalu berakhir dengan galat "dibatalkan".
  Future<void> batal(String gunungId);

  /// Menghapus cache tile dari penjelajahan online (bukan paket offline).
  Future<void> bersihkanCache();
}

/// Dipakai bila aplikasi di-build tanpa token Mapbox: peta offline tidak tersedia.
class PetaOfflineTidakTersedia implements PetaOfflineService {
  const PetaOfflineTidakTersedia();

  @override
  bool get didukung => false;

  @override
  Future<Map<String, int>> daftar() async => const {};

  @override
  Stream<ProgresUnduh> unduh(Gunung g) => Stream.error('Peta offline belum aktif di versi ini.');

  @override
  Future<void> hapus(String gunungId) async {}

  @override
  Future<void> batal(String gunungId) async {}

  @override
  Future<void> bersihkanCache() async {}
}
