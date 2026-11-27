import '../../core/geo/geo.dart';

enum StatusPaket { diunduh, mengunduh, dijeda, tersedia }

class Gunung {
  const Gunung({
    required this.id,
    required this.nama,
    required this.provinsi,
    required this.wilayah,
    required this.pulau,
    required this.ketinggian,
    required this.ukuranPaketMb,
    required this.status,
    required this.pusat,
    this.progres = 0,
    this.gambar,
    this.jumlahJalur = 0,
    this.kesulitan,
  });

  final String id;
  final String nama;
  final String provinsi;

  /// Kabupaten/wilayah administratif, mis. "Gowa & Sinjai".
  final String wilayah;

  /// Kategori filter di layar Pilih Gunung (Sulawesi, Jawa, ...).
  final String pulau;
  final int ketinggian;
  final int ukuranPaketMb;
  final StatusPaket status;

  /// Titik tengah area paket peta (biasanya puncak).
  final LatLon pusat;

  /// 0.0–1.0, hanya berarti saat mengunduh/dijeda.
  final double progres;
  final String? gambar;

  /// Jumlah jalur yang sudah dipetakan di aplikasi (0 = hanya peta dasar).
  final int jumlahJalur;

  bool get adaDataJalur => jumlahJalur > 0;
  final String? kesulitan;

  bool get siapOffline => status == StatusPaket.diunduh;

  /// Ditambahkan pengguna dari pencarian OpenStreetMap (bukan katalog bawaan).
  bool get dariOsm => id.startsWith('osm-');

  /// Disimpan untuk gunung tambahan pengguna (status paket dibaca ulang dari penyimpanan peta).
  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': nama,
    'provinsi': provinsi,
    'wilayah': wilayah,
    'pulau': pulau,
    'ketinggian': ketinggian,
    'mb': ukuranPaketMb,
    'lat': pusat.lat,
    'lon': pusat.lon,
  };

  factory Gunung.fromJson(Map<String, dynamic> j) => Gunung(
    id: j['id'] as String,
    nama: j['nama'] as String,
    provinsi: j['provinsi'] as String,
    wilayah: j['wilayah'] as String,
    pulau: j['pulau'] as String,
    ketinggian: j['ketinggian'] as int,
    ukuranPaketMb: j['mb'] as int? ?? 8,
    status: StatusPaket.tersedia,
    pusat: LatLon((j['lat'] as num).toDouble(), (j['lon'] as num).toDouble()),
  );

  Gunung copyWith({StatusPaket? status, double? progres, int? ukuranPaketMb, int? jumlahJalur}) => Gunung(
    id: id,
    nama: nama,
    provinsi: provinsi,
    wilayah: wilayah,
    pulau: pulau,
    ketinggian: ketinggian,
    ukuranPaketMb: ukuranPaketMb ?? this.ukuranPaketMb,
    status: status ?? this.status,
    pusat: pusat,
    progres: progres ?? this.progres,
    gambar: gambar,
    jumlahJalur: jumlahJalur ?? this.jumlahJalur,
    kesulitan: kesulitan,
  );
}
