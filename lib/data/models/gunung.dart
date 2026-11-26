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

  Gunung copyWith({StatusPaket? status, double? progres, int? ukuranPaketMb}) => Gunung(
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
    jumlahJalur: jumlahJalur,
    kesulitan: kesulitan,
  );
}
