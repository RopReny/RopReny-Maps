# 01 · Ringkasan proyek

**RopReny Maps** — aplikasi Android (Flutter) untuk navigasi pendakian gunung di Indonesia, dirancang
tetap berguna **tanpa sinyal**: peta offline per gunung, jalur & pos, rekam jejak GPS, peringatan keluar
jalur/percabangan, kompas, cuaca, dan layar darurat (SOS).

Bahasa aplikasi & kode: **Bahasa Indonesia** (nama kelas, variabel, teks UI).
Kebutuhan produk: [`docs/PRD.md`](../docs/PRD.md) · desain: [`docs/DESIGN.md`](../docs/DESIGN.md) & `docs/stitch/`.

## Teknologi

| Bagian | Pilihan |
|---|---|
| Framework | Flutter **3.41.5**, Dart **3.11.3** |
| State | Riverpod **3** (`Notifier`, `Provider.family`) |
| Navigasi | go_router **17** (`StatefulShellRoute` 5 tab: Peta, Jalur, Perlengkapan, Cuaca, Saya) |
| Peta | **Mapbox** `mapbox_maps_flutter` **3.35.3** (MapLibre sudah dihapus, lihat 03) |
| Database | drift (SQLite), skema **v3**: Tracks, TitikTracks, Waypoints(+gunungId), JalurImpor, JalurPengguna |
| Sensor | geolocator (GPS, foreground service saat rekam), flutter_compass, sensors_plus (barometer) |
| Lain | http (Open-Meteo cuaca & elevasi, Overpass/Nominatim OSM), file_picker (GPX/KML), share_plus |

## Kondisi saat ini (28 Nov 2026)

- `flutter analyze` bersih, **130 tes lulus**.
- APK rilis terakhir di-build dengan token Mapbox: **130,4 MB** (`build/app/outputs/flutter-apk/app-release.apk`).
  APK dengan batas kamera Indonesia dan zoom 4–18 terpasang di HP pengguna. Tampilan antarpulau telah diuji pada Peta Navigasi. Paket Standar Gunung Klabat berhasil diunduh pada build sebelumnya.
- Peta: Standar (Mapbox Outdoors), Satelit, 3D (terrain) — ketiganya bisa offline per gunung.
- Gunung dengan jalur lengkap: **Bawakaraeng** (3 jalur, geometri *perkiraan*) dan **Lembah Ramma**
  (3 jalur dari GPS Wikiloc, *terverifikasi*). ±60 gunung lain hanya peta dasar.
- Belum siap distribusi publik: build rilis masih pakai kunci debug (lihat 07).
