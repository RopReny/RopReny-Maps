# 04 · Data gunung & jalur

## Katalog bawaan (`lib/data/katalog/`)

- `katalog.dart`: `Katalog.gunung` (const) & `Katalog.jalur`. Gunung punya `jumlahJalur`; >0 = "Jalur lengkap".
- `katalog_peta_dasar.dart`: ±55 gunung populer hanya peta dasar (tanpa jalur).
- Pulau untuk filter Pilih Gunung: Sulawesi, Jawa, Sumatra, Bali, Nusa Tenggara, Kalimantan, Maluku, Papua.

### Bawakaraeng (`bawakaraeng`)
3 jalur (A Lembanna, B, C). **Geometri masih perkiraan** (`terverifikasi: false`) → peringatan keluar jalur
nonaktif sampai pengguna impor GPX survei (tab Jalur → Impor GPX / Hapus GPX).

### Lembah Ramma (`lembah-ramma`) — dari KML Wikiloc
Sumber: `puncak-talung-lembah-ramma-danau-slank-via-panaikang.kml` (root proyek; karya Yusran Satriawan di
Wikiloc — **jangan di-commit ke repo publik**). 1.979 titik, 11,69 km, loop.

| Jalur | Rute | Jarak | Naik |
|---|---|---|---|
| A `ramma-talung` | Basecamp Panaikang → Simpang (0,16 km) → Pos 2–4 → Puncak Talung 1.759 m (=Pos 5) → Lembah Ramma | 5,3 km | 615 m |
| B `ramma-slank` | Basecamp → Simpang → Pos 1–4 → Danau Slank → Lembah Ramma | 6,4 km | 501 m |
| C `ramma-lingkar` | loop penuh | 11,7 km | 694 m |

- `terverifikasi: true` (GPS asli) → alarm keluar jalur aktif.
- **Danau Slank = perkiraan** (tidak ditandai di KML; diambil dari titik foto di tepi genangan air OSM way 116507095).
- Sumber air/batas sinyal jalur Talung & nama desa basecamp belum dipastikan.
- Data dihasilkan, **jangan edit manual** [`katalog_lembah_ramma.dart`](../lib/data/katalog/katalog_lembah_ramma.dart):
  ```
  python tool/baca_kml.py <file.kml> ramma.json
  python tool/buat_lembah_ramma.py ramma.json lib/data/katalog/katalog_lembah_ramma.dart
  ```
  (geometri disederhanakan Douglas–Peucker toleransi 2,5 m; elevasi dihaluskan rata-rata 9 titik.)

## Jalur buatan pengguna (`data/jalur_pengguna.dart`, tabel JalurPengguna)

- Sumber: impor **GPX/KML**, hasil **rekaman**, atau **gambar di peta** (layar Gambar Jalur, Mapbox Outdoors:
  ketuk = titik, tekan lama = pos). ID diawali `u`.
- Bisa **Perbarui Jalur** (rekaman/berkas/OSM, dengan pratinjau), **Kelola Titik Penting**, hapus.
- Titik yang ditandai (Waypoints, per `gunungId`) muncul di urutan pos tab Jalur ("Tandaanmu"), ≤500 m dari garis;
  pada jalur buatan bisa "Jadikan pos".

## OpenStreetMap

- **Jalur otomatis**: Overpass (radius 9 km dari puncak) → graf jalan setapak → Dijkstra, maksimal 3 rute
  ([`cari_jalur_osm.dart`](../lib/features/jalur/cari_jalur_osm.dart)); muncul untuk gunung tanpa jalur.
- Gunung di luar katalog bisa dicari via Nominatim dan ditambahkan (ID `osm-…`).
- Server Overpass sering 502/timeout; coba ulang / server cermin.
