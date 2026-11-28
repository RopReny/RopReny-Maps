# 03 · Peta (Mapbox)

Semua peta memakai **Mapbox** (`mapbox_maps_flutter` 3.35.3). MapLibre/OpenFreeMap **sudah dihapus**
dari proyek (paket & kode). Tanpa token Mapbox, layar peta hanya menampilkan pratinjau skematik.

## Token

- Token publik `pk.…` disimpan di **`mapbox.env.json`** (root, **gitignored**, kunci `MAPBOX_ACCESS_TOKEN`).
- Dibaca saat kompilasi: `String.fromEnvironment` di [`mesin_peta.dart`](../lib/features/peta/map/mesin_peta.dart)
  (`tokenMapbox`, `mapboxTersedia`), dipasang di `main.dart` lewat `MapboxOptions.setAccessToken`.
- **Wajib** build/run dengan `--dart-define-from-file=mapbox.env.json` (lihat 05).
- Akun Mapbox pengguna sudah punya metode pembayaran (tanpa itu tile raster satelit/DEM ditolak HTTP 429,
  batas `-1`). Tidak perlu token rahasia `sk.` untuk build Android.

## Jenis peta (`JenisPeta` di peta_state.dart)

| Jenis | Gaya | Catatan |
|---|---|---|
| `topografi` (Standar) | `mapbox://styles/mapbox/outdoors-v12` | kontur, bayangan bukit, jalur OSM; datar (maxPitch 0) |
| `satelit` | `satellite-streets-v12` | datar, dilihat dari atas |
| `tigaDimensi` | `satellite-streets-v12` + terrain DEM (×1,35) + langit | kamera miring 60° |

Dipilih di sheet Jenis Peta; disimpan di prefs `peta.jenis`. `PetaOtomatis` membuat `PetaMapbox` dengan
kunci `mapbox-<jenis>-<gunungId>` (ganti jenis/gunung → peta dibuat ulang).

## Struktur kode peta (`lib/features/peta/map/`)

| File | Isi |
|---|---|
| `mesin_peta.dart` | interface `MesinPeta` + `MesinMapbox`; **lapisan dalam style-spec JSON** (`lapisanPetaJalur`), sumber: jalur, jejak, pos, waypoint, tujuan, saya |
| `peta_jalur_map.dart` | `PetaKontroler`, `petaBuilderProvider`, `PetaOtomatis`, mixin **`PenggerakPeta`** (semua logika: data lapisan, animasi pendaki, kamera ikut) |
| `peta_mapbox.dart` | widget `PetaMapbox` (MapWidget, batas geser, 3D on/off) |
| `penanda_pendaki.dart` | pendaki 3D buatan sendiri (model primitif diproyeksikan), **24 arah × (8 langkah + berdiri)**, dimuat bertahap |
| `penanda_peta.dart` | ikon pos & waypoint |
| `mapbox_offline.dart` | unduh/daftar/hapus/**batal** paket via TileStore & OfflineManager; `MapboxStandarOffline` |
| `satelit_offline.dart` | layanan + `PaketSatelitNotifier` paket Satelit & 3D |
| `peta_offline_service.dart` | interface `PetaOfflineService`, konstanta area (radius 0,065°, zoom 9–14) |
| `migrasi_peta_lama.dart` | hapus berkas MapLibre lama sekali saja |

## Penanda pendaki & kamera

- Navigasi dan Gambar Jalur memakai `batasKameraIndonesia` di `mesin_peta.dart`: 94,9–141,1° BT dan 11,1° LS–6,2° LU, zoom 4–18. Batas berbentuk kotak sehingga mencakup sebagian negara tetangga. Paket offline tetap diunduh per gunung.

- Titik lokasi bawaan dimatikan; penanda pendaki di lapisan `saya`, ekor jejak ikut sampai kaki.
- Animasi oleh `Ticker`: posisi meluncur linear antar fix GPS, arah hadap diredam, langkah 1,6 siklus/detik.
- Kamera mengikuti pendaki (`pindahKamera` tiap bingkai); berhenti bila peta digeser >12 px, kembali via tombol pusatkan.

## Paket offline (TileStore)

Pada instalasi dengan penyimpanan kosong, semua gunung mulai dengan 0 paket. Data jalur bawaan Bawakaraeng dan Lembah Ramma tersedia di katalog. Paket Standar dan Satelit/3D masing-masing memerlukan tindakan Unduh dari pengguna.

| Paket | ID region | Isi | Ukuran |
|---|---|---|---|
| Standar | `std-<gunungId>` | gaya Outdoors, zoom 9–14 | ±8–12 MB |
| Satelit & 3D | `sat-<gunungId>` | satellite-streets zoom 10–16 + `mapbox.mapbox-terrain-dem-v1` | ±45 MB (perkiraan) |

- Area: kotak ±0,065° (≈14×14 km) dari `Gunung.pusat` (audit P4: rute di luar kotak tak tercakup).
- Unduh dianggap berhasil hanya setelah region terbaca lengkap. **Batalkan** menutup aliran, menghapus
  data setengah jadi, dan membuang hasil bila SDK tetap menyelesaikannya di latar (`batalkanUnduhMapbox`).
- Hapus ditolak selama unduhan berjalan (sengaja; ada tes). UI: tombol *Batalkan* di Detail Gunung & ✕ di banner.
- Banner `BannerPetaOffline` melayang di atas peta bila paket gunung (sesuai jenis peta) belum ada.

## Migrasi peta lama

`hapusPetaLama()` di startup: hapus `mbgl-offline.db*` di folder files & cache aplikasi, buang prefs
`paket.*.bytes`, simpan byte yang dibebaskan (`migrasi.petaLamaBytes`), tandai `migrasi.petaLamaDihapus`.
Hasilnya tampil di Pengaturan. Lulus tes; **belum diverifikasi di HP**.
