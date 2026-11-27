/// Path semua rute. Nomor layar mengacu ke PRD / docs/stitch.
abstract final class Routes {
  // Alur 1 — onboarding (01–03)
  static const onboarding1 = '/onboarding/1';
  static const onboarding2 = '/onboarding/2';
  static const izinLokasi = '/onboarding/3';

  // Alur 2 — persiapan (04–08)
  static const pilihGunung = '/gunung';
  static String detailGunung(String gunungId) => '/gunung/$gunungId';
  static String detailJalur(String gunungId, String jalurId) => '/gunung/$gunungId/jalur/$jalurId';
  static String bandingkanJalur(String gunungId) => '/gunung/$gunungId/bandingkan';
  static String rencanaPendakian(String gunungId) => '/gunung/$gunungId/rencana';

  // Bottom navigation (09, 14, 13, 15, 18)
  static const peta = '/peta';
  static const jalur = '/jalur';
  static const perlengkapan = '/perlengkapan';

  /// Kompas penuh (13): dibuka dari kompas mini di peta (tekan lama).
  static const kompas = '/kompas';
  static const cuaca = '/cuaca';
  static const saya = '/saya';
  static const pengaturan = '/saya/pengaturan'; // 19

  /// Gambar jalur sendiri di peta gunung (layar penuh).
  static String gambarJalur(String gunungId) => '/gambar-jalur/$gunungId';

  /// Tambah/ubah titik penting jalur buatan sendiri.
  static String kelolaTitik(String gunungId, String jalurId) => '/gambar-jalur/$gunungId/titik/$jalurId';

  /// Peta layar penuh (tanpa header & tab), kompas tetap tampil.
  static const petaLayarPenuh = '/peta-penuh';

  /// 12 — state peringatan di layar peta.
  static String petaPeringatan(String jenis) => '/peta?peringatan=$jenis';

  // Layar penuh lain
  static const darurat = '/darurat'; // 16
  static String ringkasan(String trackId) => '/ringkasan/$trackId'; // 17
  static String riwayatDetail(String trackId) => '/ringkasan/$trackId?riwayat=1'; // 18 → 17
}
