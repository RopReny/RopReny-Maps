import 'package:material_symbols_icons/symbols.dart';

import '../../core/geo/geo.dart';
import '../models/gunung.dart';
import 'katalog_lembah_ramma.dart';
import 'katalog_peta_dasar.dart';
import '../models/jalur.dart';

/// Katalog bawaan aplikasi: daftar gunung, jalur, dan pos.
/// Geometri jalur Bawakaraeng masih perkiraan; impor GPX survei menggantikannya.
abstract final class Katalog {
  static const gunung = <Gunung>[
    Gunung(
      id: 'bawakaraeng',
      pusat: LatLon(-5.3173, 119.944),
      nama: 'Gunung Bawakaraeng',
      provinsi: 'Sulawesi Selatan',
      wilayah: 'Gowa & Sinjai',
      pulau: 'Sulawesi',
      ketinggian: 2830,
      ukuranPaketMb: 8,
      status: StatusPaket.tersedia,
      gambar: 'assets/images/bawakaraeng_cover.jpg',
      jumlahJalur: 3,
      kesulitan: 'Sedang–Sulit',
    ),
    // Lembah Ramma (jalur GPS Wikiloc: Puncak Talung & Danau Slank via Panaikang).
    gunungLembahRamma,
    Gunung(
      id: 'rinjani',
      pusat: LatLon(-8.4111, 116.4572),
      nama: 'Gunung Rinjani',
      provinsi: 'NTB',
      wilayah: 'Lombok',
      pulau: 'Nusa Tenggara',
      ketinggian: 3726,
      ukuranPaketMb: 12,
      status: StatusPaket.tersedia,
      gambar: 'assets/images/rinjani.jpg',
      jumlahJalur: 0,
      kesulitan: 'Sulit',
    ),
    Gunung(
      id: 'latimojong',
      pusat: LatLon(-3.3836, 120.0223),
      nama: 'Gunung Latimojong',
      provinsi: 'Sulawesi Selatan',
      wilayah: 'Enrekang',
      pulau: 'Sulawesi',
      ketinggian: 3478,
      ukuranPaketMb: 9,
      status: StatusPaket.tersedia,
      jumlahJalur: 0,
    ),
    Gunung(
      id: 'semeru',
      pusat: LatLon(-8.1077, 112.9224),
      nama: 'Gunung Semeru',
      provinsi: 'Jawa Timur',
      wilayah: 'Lumajang & Malang',
      pulau: 'Jawa',
      ketinggian: 3676,
      ukuranPaketMb: 11,
      status: StatusPaket.tersedia,
      jumlahJalur: 0,
    ),
    Gunung(
      id: 'gede',
      pusat: LatLon(-6.7834, 106.9806),
      nama: 'Gunung Gede',
      provinsi: 'Jawa Barat',
      wilayah: 'Cianjur & Bogor',
      pulau: 'Jawa',
      ketinggian: 2958,
      ukuranPaketMb: 8,
      status: StatusPaket.tersedia,
      jumlahJalur: 0,
    ),
    // Gunung pendakian populer lain (peta dasar, tanpa data jalur).
    ...gunungPetaDasar,
  ];

  static const pulau = ['Sulawesi', 'Jawa', 'Sumatra', 'Bali', 'Nusa Tenggara', 'Kalimantan', 'Maluku', 'Papua'];

  /// Pulau/kelompok untuk nama provinsi (dipakai gunung tambahan dari OpenStreetMap).
  static String pulauDariProvinsi(String provinsi) {
    final p = provinsi.toLowerCase();
    if (p.contains('sulawesi') || p.contains('gorontalo')) return 'Sulawesi';
    if (p.contains('jawa') || p.contains('jakarta') || p.contains('banten') || p.contains('yogyakarta')) return 'Jawa';
    if (p.contains('sumatera') ||
        p.contains('sumatra') ||
        p.contains('aceh') ||
        p.contains('riau') ||
        p.contains('jambi') ||
        p.contains('bengkulu') ||
        p.contains('lampung') ||
        p.contains('bangka')) {
      return 'Sumatra';
    }
    if (p.contains('bali')) return 'Bali';
    if (p.contains('nusa tenggara')) return 'Nusa Tenggara';
    if (p.contains('kalimantan')) return 'Kalimantan';
    if (p.contains('maluku')) return 'Maluku';
    if (p.contains('papua')) return 'Papua';
    return 'Lainnya';
  }

  static const totalPenyimpananMb = 2048;

  static final jalur = <Jalur>[
    Jalur(
      id: 'lembanna',
      gunungId: 'bawakaraeng',
      kode: 'A',
      nama: 'Lembanna',
      basecamp: const Basecamp(
        nama: "Lembanna (Pata'pata)",
        alamat: 'Basecamp Lembanna, Tombolo Pao, Kab. Gowa',
        ketinggian: 1450,
      ),
      deskripsi: 'Titik start Dusun Lembanna. Vegetasi pinus rapat dan pos peristirahatan lengkap.',
      label: 'Rute Favorit',
      jarakKm: 12.4,
      elevasiNaik: 1380,
      waktu: '7–8',
      ritme: 'Ritme normal',
      mataAir: 'Pos 2, 5, 8',
      jumlahSumberAir: 3,
      kemiringan: 18,
      kemiringanLabel: 'Sedang',
      kesulitan: 'Sedang',
      grade: 'Grade 2',
      batasSinyal: 'Pos 1',
      rekomendasiProfil: 'Pendaki Pemula & Keluarga',
      rekomendasiDeskripsi:
          'Rute paling stabil dengan sumber air melimpah, jalur bertangga batu tertata rapi, dan risiko tersesat minim.',
      geometri: const [
        LatLon(-5.261, 119.9205),
        LatLon(-5.27, 119.923),
        LatLon(-5.279, 119.9262),
        LatLon(-5.285, 119.929),
        LatLon(-5.2935, 119.932),
        LatLon(-5.301, 119.9355),
        LatLon(-5.309, 119.94),
        LatLon(-5.3173, 119.944),
      ],
      profil: const [
        (km: 0, elevasi: 1450),
        (km: 1.6, elevasi: 1620),
        (km: 3.4, elevasi: 1975),
        (km: 4.6, elevasi: 2315),
        (km: 5.8, elevasi: 2410),
        (km: 8.2, elevasi: 2450),
        (km: 10.6, elevasi: 2710),
        (km: 12.4, elevasi: 2830),
      ],
      pos: const [
        PosPendakian(
          nama: 'Basecamp Lembanna',
          lokasi: LatLon(-5.261, 119.9205),
          elevasi: 1450,
          jarakKm: 0,
          jenis: JenisPos.basecamp,
          deskripsi: 'Registrasi SIMAKSI & briefing kelayakan perlengkapan oleh pengelola rute.',
          tags: [TagPos(Symbols.local_parking, 'Parkir Aman'), TagPos(Symbols.storefront, 'Warung Logistik')],
        ),
        PosPendakian(
          nama: 'Pos 1 Hutan Pinus',
          lokasi: LatLon(-5.27, 119.923),
          elevasi: 1620,
          jarakKm: 1.6,
          jenis: JenisPos.pos,
          deskripsi: 'Sinyal seluler terakhir. Hutan tusam rapat dengan kontur tanah landai teratur.',
          tags: [TagPos(Symbols.signal_cellular_off, 'Batas Seluler', NadaTag.hati)],
        ),
        PosPendakian(
          nama: 'Pos 2 Mata Air',
          lokasi: LatLon(-5.279, 119.9262),
          elevasi: 1975,
          jarakKm: 3.4,
          jenis: JenisPos.sumberAir,
          subjudul: 'Titik Air Utama #1',
          deskripsi: 'Debit air melimpah sepanjang tahun, area camp muat hingga 6 tenda standar.',
          tags: [
            TagPos(Symbols.camping, 'Camp 6 Tenda'),
            TagPos(Symbols.check_circle, 'Air Minum Langsung', NadaTag.sukses),
          ],
        ),
        PosPendakian(
          nama: 'Pos 3 Simpang Lembah Ramma',
          lokasi: LatLon(-5.285, 119.929),
          elevasi: 2315,
          jarakKm: 4.6,
          jenis: JenisPos.persimpangan,
          deskripsi: 'Persimpangan jalur Lembah Ramma & jalur puncak terjal.',
          tags: [TagPos(Symbols.fork_right, 'Simpang Lembah Ramma', NadaTag.hati)],
        ),
        PosPendakian(
          nama: 'Pos 5 Mata Air & Simpang',
          lokasi: LatLon(-5.2935, 119.932),
          elevasi: 2410,
          jarakKm: 5.8,
          jenis: JenisPos.sumberAir,
          subjudul: 'Titik Air Utama #2',
          deskripsi: 'Sumber air tengah jalur sebelum punggungan terbuka. Aliran pipa alami di sisi kiri lembah.',
          tags: [TagPos(Symbols.altitude, 'Vegetasi Lumut Basah')],
        ),
        PosPendakian(
          nama: 'Pos 8 Pertemuan Jalur',
          lokasi: LatLon(-5.301, 119.9355),
          elevasi: 2450,
          jarakKm: 8.2,
          jenis: JenisPos.persimpangan,
          deskripsi: 'Titik temu dengan Jalur Tassoso (Jalur B). Area punggungan angin kencang.',
          tags: [TagPos(Symbols.air, 'Rawan Badai Kabut', NadaTag.hati)],
        ),
        PosPendakian(
          nama: 'Pos 9 Pasar Anjayya',
          lokasi: LatLon(-5.309, 119.94),
          elevasi: 2710,
          jarakKm: 10.6,
          jenis: JenisPos.titikTemu,
          subjudul: 'Titik Temu Tiga Jalur (A+B+C)',
          deskripsi: 'Lembah luas persimpangan jalur Lembanna, Tassoso, dan Bulu Baria. Terdapat kubangan air musiman.',
          tags: [TagPos(Symbols.explore, 'Titik Navigasi Kunci'), TagPos(Symbols.water, 'Air Terbatas', NadaTag.hati)],
        ),
        PosPendakian(
          nama: 'Puncak Bawakaraeng',
          lokasi: LatLon(-5.3173, 119.944),
          elevasi: 2830,
          jarakKm: 12.4,
          jenis: JenisPos.puncak,
          subjudul: 'Titik Akhir Navigasi',
          deskripsi:
              'Tugu triangulasi puncak & batas akhir navigasi naik. Panorama bibir kaldera dan Gunung Lompobattang.',
          tags: [TagPos(Symbols.done_all, 'Target Selesai', NadaTag.sukses)],
        ),
      ],
    ),
    Jalur(
      id: 'tassoso',
      gunungId: 'bawakaraeng',
      kode: 'B',
      nama: 'Tassoso',
      basecamp: const Basecamp(
        nama: 'Tassoso (Lembah Hijau)',
        alamat: 'Basecamp Tassoso, Manuju, Kab. Gowa Timur',
        ketinggian: 1200,
      ),
      deskripsi: 'Titik awal Desa Tassoso, Tompobulu. Rute terpanjang dengan kemiringan lebih bersahabat bagi lutut.',
      label: 'Paling Landai',
      jarakKm: 15.2,
      elevasiNaik: 1630,
      waktu: '9–10',
      ritme: 'Ritme santai',
      mataAir: 'Pos 4 & 7',
      jumlahSumberAir: 4,
      kemiringan: 14,
      kemiringanLabel: 'Landai',
      kesulitan: 'Sedang-Sulit',
      grade: 'Grade 3',
      batasSinyal: 'Basecamp',
      rekomendasiProfil: 'Pencari Lanskap & Fotografi',
      rekomendasiDeskripsi:
          'Panorama lembah hijau terbuka dan danau kawah alami. Sangat cocok bagi pendaki santai penikmat lanskap.',
      geometri: const [
        LatLon(-5.293, 119.985),
        LatLon(-5.296, 119.97),
        LatLon(-5.299, 119.952),
        LatLon(-5.301, 119.9355),
        LatLon(-5.309, 119.94),
        LatLon(-5.3173, 119.944),
      ],
      profil: const [
        (km: 0, elevasi: 1200),
        (km: 3, elevasi: 1480),
        (km: 6.2, elevasi: 1820),
        (km: 9.4, elevasi: 2150),
        (km: 11.8, elevasi: 2450),
        (km: 13.6, elevasi: 2710),
        (km: 15.2, elevasi: 2830),
      ],
      pos: const [
        PosPendakian(
          nama: 'Basecamp Tassoso',
          lokasi: LatLon(-5.293, 119.985),
          elevasi: 1200,
          jarakKm: 0,
          jenis: JenisPos.basecamp,
          deskripsi: 'Registrasi di rumah warga, area parkir terbatas.',
          tags: [TagPos(Symbols.local_parking, 'Parkir Terbatas')],
        ),
        PosPendakian(
          nama: 'Pos 4 Telaga',
          lokasi: LatLon(-5.296, 119.97),
          elevasi: 1820,
          jarakKm: 6.2,
          jenis: JenisPos.sumberAir,
          subjudul: 'Titik Air Utama #1',
          deskripsi: 'Telaga kecil di lembah hijau, air jernih sepanjang tahun.',
          tags: [TagPos(Symbols.camping, 'Camp 8 Tenda')],
        ),
        PosPendakian(
          nama: 'Pos 7 Mata Air',
          lokasi: LatLon(-5.299, 119.952),
          elevasi: 2150,
          jarakKm: 9.4,
          jenis: JenisPos.sumberAir,
          subjudul: 'Titik Air Utama #2',
          deskripsi: 'Mata air terakhir sebelum bertemu Jalur Lembanna.',
        ),
        PosPendakian(
          nama: 'Pos 8 Pertemuan Jalur',
          lokasi: LatLon(-5.301, 119.9355),
          elevasi: 2450,
          jarakKm: 11.8,
          jenis: JenisPos.persimpangan,
          deskripsi: 'Titik temu dengan Jalur Lembanna (Jalur A).',
        ),
        PosPendakian(
          nama: 'Puncak Bawakaraeng',
          lokasi: LatLon(-5.3173, 119.944),
          elevasi: 2830,
          jarakKm: 15.2,
          jenis: JenisPos.puncak,
          subjudul: 'Titik Akhir Navigasi',
          deskripsi: 'Tugu triangulasi puncak.',
          tags: [TagPos(Symbols.done_all, 'Target Selesai', NadaTag.sukses)],
        ),
      ],
    ),
    Jalur(
      id: 'bulu-baria',
      gunungId: 'bawakaraeng',
      kode: 'C',
      nama: 'Bulu Baria',
      basecamp: const Basecamp(nama: 'Bulu Baria', alamat: 'Basecamp Bulu Baria, Kab. Sinjai', ketinggian: 1580),
      deskripsi: 'Jalur teknis bebatuan cadas via punggungan Bulu Baria. Membutuhkan navigasi teliti dan fisik prima.',
      label: 'Tercepat & Curam',
      jarakKm: 9.8,
      elevasiNaik: 1250,
      waktu: '6–7',
      ritme: 'Ritme cepat',
      mataAir: 'Pos 2 Cadas',
      jumlahSumberAir: 1,
      kemiringan: 28,
      kemiringanLabel: 'Terjal',
      kesulitan: 'Ekstrem',
      grade: 'Grade 4+',
      batasSinyal: 'Pos 2',
      rekomendasiProfil: 'Ultra / Trail Running',
      rekomendasiDeskripsi:
          'Paling singkat secara durasi namun membutuhkan stamina prima dan kemampuan scramble tebing terjal.',
      geometri: const [
        LatLon(-5.345, 119.905),
        LatLon(-5.338, 119.918),
        LatLon(-5.309, 119.94),
        LatLon(-5.3173, 119.944),
      ],
      profil: const [
        (km: 0, elevasi: 1580),
        (km: 2.2, elevasi: 1900),
        (km: 4.6, elevasi: 2280),
        (km: 7.4, elevasi: 2600),
        (km: 8.6, elevasi: 2710),
        (km: 9.8, elevasi: 2830),
      ],
      pos: const [
        PosPendakian(
          nama: 'Basecamp Bulu Baria',
          lokasi: LatLon(-5.345, 119.905),
          elevasi: 1580,
          jarakKm: 0,
          jenis: JenisPos.basecamp,
          deskripsi: 'Pos registrasi kecil di tepi kebun warga.',
        ),
        PosPendakian(
          nama: 'Pos 2 Cadas',
          lokasi: LatLon(-5.338, 119.918),
          elevasi: 1900,
          jarakKm: 2.2,
          jenis: JenisPos.sumberAir,
          subjudul: 'Satu-satunya Titik Air',
          deskripsi: 'Rembesan air di celah batu cadas, debit kecil saat kemarau.',
          tags: [TagPos(Symbols.water, 'Air Terbatas', NadaTag.hati)],
        ),
        PosPendakian(
          nama: 'Pos 9 Pasar Anjayya',
          lokasi: LatLon(-5.309, 119.94),
          elevasi: 2710,
          jarakKm: 8.6,
          jenis: JenisPos.titikTemu,
          subjudul: 'Titik Temu Tiga Jalur (A+B+C)',
          deskripsi: 'Bertemu Jalur Lembanna dan Tassoso.',
        ),
        PosPendakian(
          nama: 'Puncak Bawakaraeng',
          lokasi: LatLon(-5.3173, 119.944),
          elevasi: 2830,
          jarakKm: 9.8,
          jenis: JenisPos.puncak,
          subjudul: 'Titik Akhir Navigasi',
          deskripsi: 'Tugu triangulasi puncak.',
          tags: [TagPos(Symbols.done_all, 'Target Selesai', NadaTag.sukses)],
        ),
      ],
    ),
    ...jalurLembahRamma,
  ];
}
