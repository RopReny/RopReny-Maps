<p align="center">
  <img src="assets/brand/ikon_launcher.png" width="96" alt="Logo RopReny Maps">
</p>

<h1 align="center">RopReny Maps</h1>

<p align="center">
  Aplikasi navigasi pendakian gunung <b>offline</b> untuk Android — peta, GPS, kompas, rekam jejak,
  peringatan keluar jalur, dan alat darurat yang tetap bekerja tanpa sinyal.
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.41-02569B?logo=flutter">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart">
  <img alt="Platform" src="https://img.shields.io/badge/platform-Android-3DDC84?logo=android">
  <img alt="Status" src="https://img.shields.io/badge/status-pengembangan-orange">
</p>

---

## Tentang

Banyak jalur pendakian di Indonesia berada di luar jangkauan sinyal seluler. RopReny Maps dibuat agar
pendaki tetap bisa tahu **di mana posisinya, ke mana arah pos berikutnya, dan kapan harus putar balik**
— seluruhnya dari ponsel, tanpa internet di jalur.

Unduh paket peta gunung selagi ada WiFi/sinyal, pilih jalur pendakian, lalu semuanya berjalan offline:
GPS, kompas, rekam jejak, peringatan, dan sinyal darurat.

> **Gunung percontohan:** Gunung Bawakaraeng (Sulawesi Selatan) dengan 3 jalur — Lembanna, Tassoso,
> dan Bulu Baria — lengkap dengan pos, mata air, dan profil elevasi. 59 gunung lain di 8 pulau tersedia
> sebagai *peta dasar* (peta offline tanpa data jalur).

## Tangkapan Layar

| Pilih Gunung | Detail & Pilih Jalur | Peta Navigasi | Peta Layar Penuh |
|:---:|:---:|:---:|:---:|
| <img src="test/goldens/04_pilih_gunung.png" width="200"> | <img src="test/goldens/05_detail_gunung.png" width="200"> | <img src="test/goldens/09_peta_navigasi.png" width="200"> | <img src="test/goldens/09b_peta_layar_penuh.png" width="200"> |

| Darurat SOS | Perlengkapan | Cuaca | Riwayat |
|:---:|:---:|:---:|:---:|
| <img src="test/goldens/16_darurat.png" width="200"> | <img src="test/goldens/20_perlengkapan.png" width="200"> | <img src="test/goldens/15_cuaca.png" width="200"> | <img src="test/goldens/18_saya.png" width="200"> |

<sub>Gambar dirender otomatis oleh widget test (`test/screenshots_test.dart`); di pengujian peta memakai pratinjau skematik, di ponsel memakai peta Mapbox asli.</sub>

## Fitur

### Peta & navigasi
- **Peta vektor offline** (Mapbox Outdoors). Paket ±14×14 km per gunung, zoom 9–14.
- **Ikon penanda** basecamp, pos, mata air, persimpangan, puncak, dan titik pribadi + legenda.
- **Navigasi pos**: pos berikutnya, jarak *menyusuri jalur*, estimasi tiba (kecepatan + aturan Naismith),
  dan panah arah yang **mengikuti kelokan jalur**.
- **Navigasi ke titik**: ke pos mana pun (menyusuri jalur), ke titik yang ditandai, atau
  **kembali menyusuri jejak sendiri** (TracBack) saat tersesat.
- **Rute jalan raya ke basecamp** lewat Google Maps (untuk perjalanan dari kota).
- **Peta layar penuh** dengan kompas mini, panel target, dan tombol SOS.
- **Jalur otomatis dari OpenStreetMap**: saat membuka gunung tanpa data jalur, aplikasi mencari jalan setapak
  menuju puncak (Overpass API) dan menawarkannya, mis. *Jalur Pendakian Gunung Latimojong* (±9 km).
- **Titik penting** pada jalur sendiri: pos, mata air, area camp, shelter, titik sinyal HP, titik rawan,
  spot pemandangan, persimpangan, puncak — bisa ditambah/diubah kapan saja.
- **Jalur buatan sendiri** untuk gunung mana pun, dengan tiga cara: impor berkas **GPX / KML** (Strava, Wikiloc,
  AllTrails, Gaia GPS, Garmin, Google Earth), **gambar di peta** (ketuk titik demi titik, tandai pos & mata air;
  ketinggian diambil otomatis bila online), atau **rekam di lapangan** lalu jadikan jalur. Arah otomatis dibalik bila
  perlu, waypoint menjadi pos, dan jalur langsung bisa dipakai navigasi pos & peringatan keluar jalur.
- **Impor GPX** hasil survei untuk mengganti garis jalur bawaan; ekspor jalur & jejak ke GPX.

### Peringatan keselamatan
- **Keluar jalur**, **salah masuk jalur lain**, dan **percabangan di depan** — getar + suara, dari tab mana pun.
- **Jam terbenam** dihitung offline + **alarm putar balik** (dengan saran jam otomatis).
- **Pemantau baterai**: perkiraan sisa waktu dari laju pemakaian nyata, peringatan 30% & 15%.

### Rekam jejak
- Rekam GPS di latar belakang (tetap berjalan saat layar mati), penyaringan titik GPS melompat.
- Ringkasan pendakian: jarak, durasi, elevasi naik/turun, profil elevasi, foto waypoint; riwayat tersimpan lokal.

### Darurat
- Koordinat siap disalin/dibacakan (DMS, desimal, UTM) + akurasi GPS.
- **SMS lokasi** berisi koordinat (dikirim manual dari aplikasi SMS), panggilan cepat kontak darurat & 112.
- **Senter SOS** (lampu kilat berpola ··· ––– ···) dan **peluit SOS** 3,1 kHz.

### Persiapan
- **Wajib pilih jalur** sebelum navigasi; rencana lintas jalur (naik–turun beda jalur) & perbandingan jalur.
- **Perlengkapan**: daftar bawaan buatan sendiri dengan jumlah & satuan, templat pendakian, penanda barang
  penting sesuai prakiraan cuaca puncak.
- **Cuaca** per zona ketinggian (puncak, camp, basecamp) dari Open-Meteo, diperbarui otomatis & tersimpan offline.
- **Cari gunung** per pulau, filter, dan pencarian gunung lain di seluruh Indonesia via OpenStreetMap.
- Bagikan rencana pendakian (jalur, estimasi, koordinat pos) ke keluarga.

## Teknologi

| Bagian | Paket / layanan |
|---|---|
| Framework | Flutter 3.41, Dart 3.11, Material 3 |
| State & navigasi | `flutter_riverpod` 3, `go_router` 17 |
| Peta | `mapbox_maps_flutter` dengan gaya Outdoors dan Satellite Streets |
| Sensor | `geolocator` (GPS + foreground service), `flutter_compass`, `sensors_plus` (barometer), `battery_plus` |
| Data lokal | `drift` (SQLite) untuk jejak, waypoint, & jalur impor; `shared_preferences` |
| Lain-lain | `http`, `xml` (GPX), `share_plus`, `file_picker`, `image_picker`, `url_launcher`, `torch_light`, `audioplayers` |

## Struktur Proyek

```
lib/
├── core/            # tema, router, widget umum, geo (jarak, proyeksi, matahari, koordinat), GPX, sensor
├── data/            # model, katalog gunung & jalur, database drift, provider data
└── features/
    ├── onboarding/  # 01–03 pengenalan & izin lokasi
    ├── gunung/      # 04–05 pilih gunung, detail, pencarian OSM
    ├── jalur/       # 06–08 & 14 detail/bandingkan/rencana jalur, tab Jalur
    ├── peta/        # 09–12 peta navigasi, layar penuh, peringatan, lapisan, tandai titik
    ├── navigasi/    # mesin navigasi, rekaman, tujuan, baterai, waktu terang, pengawas keselamatan
    ├── kompas/      # 13 kompas & altimeter
    ├── cuaca/       # 15 prakiraan cuaca
    ├── darurat/     # 16 SOS, sinyal senter & peluit
    ├── pendakian/   # 17 ringkasan pendakian
    ├── persiapan/   # tab Perlengkapan
    └── profil/      # 18–19 profil, riwayat, pengaturan
docs/                # PRD, design system, referensi desain Stitch (layar 01–19)
test/                # unit & widget test, golden screenshot
```

## Menjalankan

**Prasyarat:** Flutter 3.41+ (Dart 3.11+), Android SDK (minSdk 23), perangkat Android fisik untuk GPS,
kompas, barometer, dan peta Mapbox. Untuk peta serta unduhan offline, isi `mapbox.env.json` di akar proyek dengan token publik Mapbox, misalnya `{"MAPBOX_ACCESS_TOKEN":"pk.…"}`. Gunakan argumen yang sama pada konfigurasi Run IDE.

```bash
flutter pub get
dart run build_runner build          # bila mengubah tabel database drift
flutter run --dart-define-from-file=mapbox.env.json
flutter build apk --release --dart-define-from-file=mapbox.env.json
```

Ikon aplikasi dibuat dari `assets/brand/` dengan `dart run flutter_launcher_icons`.

### Pengujian

```bash
flutter test --exclude-tags screenshot                       # unit & widget test
flutter test test/screenshots_test.dart --tags screenshot     # bandingkan golden screenshot
flutter test test/screenshots_test.dart --update-goldens --tags screenshot   # perbarui golden
```

Sensor, peta, HTTP, dan database diganti tiruan di `test/helpers/` sehingga seluruh alur (rekam jejak,
peringatan keluar jalur, navigasi menyusuri jalur, cuaca, unduhan, pencarian) teruji tanpa perangkat.

## Status & Batasan

Aplikasi ini masih dalam pengembangan. Sebelum dipakai untuk pendakian sungguhan:

- ⚠️ **Garis jalur Bawakaraeng masih perkiraan** (dari posisi pos). Peringatan keluar jalur baru aktif
  setelah GPX hasil survei diimpor di tab Jalur.
- ⚠️ **Nomor kontak basecamp & SAR di layar Darurat masih contoh** dan wajib diganti dengan nomor resmi.
  Hanya 112 yang merupakan nomor darurat nasional.
- Gunung selain Bawakaraeng hanya memiliki **peta dasar** sampai pengguna menambahkan jalurnya sendiri (GPX/KML/rekaman).
- Berkas KMZ (KML terkompresi) belum didukung.
- Peta satelit dan medan 3D menggunakan paket unduhan tersendiri. Akun/sinkronisasi dan penandatanganan produksi masih dalam pengembangan.
- Pengujian lapangan (GPS di hutan, rekam dengan layar mati berjam-jam, unduhan offline) masih berjalan.

Selalu bawa peta & kompas fisik, beri tahu rencana pendakian ke orang lain, dan patuhi aturan pengelola jalur.

## Peta Jalan

- [ ] Uji lapangan & GPX survei jalur Bawakaraeng
- [ ] Nomor kontak darurat resmi per basecamp
- [ ] Pengingat kabar ke keluarga & titik sinyal seluler di peta
- [ ] Berat ransel di Perlengkapan
- [ ] Data jalur gunung lain
- [ ] Build rilis Play Store (keystore, kebijakan privasi)
- [ ] Login opsional & cadangan riwayat

## Sumber Data & Atribusi

- Peta: © [kontributor OpenStreetMap](https://www.openstreetmap.org/copyright) (ODbL), gaya dan tile oleh [Mapbox](https://www.mapbox.com/).
- Pencarian & koordinat gunung: [Nominatim](https://nominatim.org) / OpenStreetMap.
- Jalur otomatis: [Overpass API](https://overpass-api.de) / OpenStreetMap. `test/fixtures/overpass_latimojong.json` berisi data OSM (ODbL).
- Cuaca & elevasi: [Open-Meteo](https://open-meteo.com) (CC BY 4.0).
- Ikon: Material Symbols (Apache 2.0). Font: Inter & Plus Jakarta Sans (SIL OFL).

## Lisensi

Belum ditentukan.
