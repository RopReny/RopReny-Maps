# 07 · Pekerjaan terbuka

Urut prioritas. Rincian bug bernomor (01–26, P1–P7) ada di
[`../audit-bug-2026-11-27.md`](../audit-bug-2026-11-27.md).

## Segera (verifikasi di HP)

Cek lanjutan di HP setelah pemasangan APK dan uji unduhan Standar Gunung Klabat:
   - Pada perangkat uji dengan instalasi baru tanpa pemulihan data, cek Manajemen Peta Offline menampilkan 0 paket sebelum unduhan pertama (sudah lulus tes otomatis).
   - Pengaturan → Manajemen Peta Offline menampilkan "Peta lama … X MB dibebaskan" (migrasi bekerja).
     Bila "Tidak ada sisa" padahal dulu ada paket MapLibre → cari lokasi berkas lain.
   - Unduh paket **Standar** & **Satelit/3D** Bawakaraeng/Lembah Ramma, lalu **mode pesawat** → peta tetap tampil.
   - Tombol **Batalkan** saat unduh; region tidak muncul lagi setelah buka ulang aplikasi.
   - Layar **Gambar Jalur** (Mapbox): ketuk & tekan lama bekerja.
   - Periksa batas geser Indonesia dan batas zoom 4 pada Navigasi serta Gambar Jalur di HP.
   - Penanda pendaki & garis jejak saat **berjalan sungguhan**.
   - **Desain baru seluruh aplikasi** di HP: keterbacaan di bawah matahari, ukuran sentuh dengan sarung tangan,
     layar Peta saat merekam, sheet Tandai Titik di layar kecil (kartu GPS di sheet masih kartu bertumpuk).

## Tinggi
- Bug keselamatan di audit **01–08** (SOS koordinat lama, nama gunung di SOS, kontak contoh, pemulihan fase
  turun, pos terakhir dianggap puncak, ganti rencana saat merekam, reset alarm, sambungan segmen GPX fiktif)
  — belum dikerjakan.
- Audit **P4**: area paket kotak ±0,065° tidak menjamin seluruh jalur tercakup.
- Survei geometri **Bawakaraeng** (masih perkiraan); lengkapi data air/sinyal **Lembah Ramma**, pastikan lokasi Danau Slank.

## Sedang
- Komponen lama yang kini jarang dipakai (`MetricTile`, `TwoColumnGrid`, `EyebrowLabel`, `SectionHeader`,
  `OutlineRowButton`) bisa dibersihkan bila tak ada pemakai tersisa.
- Ilustrasi onboarding & `CompassDial` belum disesuaikan penuh dengan bahasa visual baru.
- Audit **09–22** (jeda menghitung jarak, dua track terbuka, jejak riwayat beda, zona waktu cuaca, dll.).
- **README** masih menyebut MapLibre/OpenFreeMap — perlu diperbarui ke Mapbox (README boleh diubah; `docs/` tidak).
- Build rilis masih **kunci debug** → siapkan keystore produksi sebelum distribusi (keystore/key.properties jangan di-commit).
- Batas penyimpanan TileStore Mapbox belum diatur; bila banyak paket gagal → `setDiskQuota`.

## Rendah
- Audit **23–26** (salin koordinat saat GPS kosong, foto batal memakan ruang, nomor pos ganda, prakiraan per 2 jam).
- Roadmap PRD: pengingat kabar keluarga, berat ransel, login opsional, cadangan riwayat.
- Penanda pendaki bisa diganti model 3D asli (Mapbox ModelLayer `.glb`) — fitur Mapbox masih eksperimental.
