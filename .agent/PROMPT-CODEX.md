# Prompt untuk Codex

Salin seluruh blok di bawah ke Codex di awal sesi, lalu tambahkan tugasnya di bagian paling bawah.

---

Kamu melanjutkan proyek **RopReny Maps**: aplikasi Flutter (Android) untuk navigasi pendakian gunung
di Indonesia yang tetap berguna tanpa sinyal. Bahasa UI dan penamaan kode memakai Bahasa Indonesia.
Balas saya dalam Bahasa Indonesia.

## Langkah 1 — Baca folder `.agent/` dulu, sebelum menyentuh kode

Folder `.agent/` adalah catatan kerja proyek. Baca sesuai urutan ini:

1. `.agent/README.md`: daftar isi dan cara memperbarui catatan.
2. `.agent/01-ringkasan-proyek.md`: aplikasi ini apa, teknologinya, kondisi terkini.
3. `.agent/08-aturan-kerja.md`: aturan wajib (larangan & cara kerja).
4. `.agent/07-pekerjaan-terbuka.md`: yang belum selesai, urut prioritas.
5. `.agent/02-arsitektur.md`: peta folder `lib/` dan provider penting.
6. Sesuai tugas: `03-peta-mapbox.md` (peta, offline, penanda pendaki), `04-data-jalur.md` (katalog & jalur),
   `05-build-tes-perangkat.md` (perintah, tes, ADB, jebakan alat), `06-riwayat-fitur.md` (yang sudah selesai).
7. Untuk bug bernomor (01–26, P1–P7), lihat `audit-bug-2026-11-27.md` di root.

Sebelum mengubah apa pun, tulis singkat ke saya:
- file mana yang akan diubah dan alasannya, berdasarkan `02-arsitektur.md` dan file `.agent` terkait;
- bagian `.agent/` mana yang nanti perlu diperbarui.

## Posisi proyek saat ini (28 November 2026)

- Flutter 3.41.5 / Dart 3.11.3, Riverpod 3, go_router 17, drift (skema v3), **Mapbox** (`mapbox_maps_flutter` 3.35.3).
  MapLibre sudah dihapus seluruhnya.
- `flutter analyze` bersih, **129 tes lulus**. APK rilis terakhir 130,4 MB, **belum terpasang di HP**.
- Peta: Standar (Mapbox Outdoors), Satelit, dan 3D (terrain). Ketiganya punya paket offline per gunung
  (`std-<id>` dan `sat-<id>`) yang bisa diunduh, dihapus, dan dibatalkan.
- Startup menghapus berkas peta lama MapLibre sekali saja. Lulus tes, belum diverifikasi di HP.
- Jalur lengkap tersedia untuk Bawakaraeng (geometri masih **perkiraan**) dan Lembah Ramma (3 jalur dari GPS
  KML, terverifikasi; lokasi Danau Slank masih perkiraan).
- Fitur lain sudah jalan: rekam jejak dengan penanda pendaki 3D 360° beranimasi, jalur buatan sendiri
  (GPX/KML/rekaman/gambar), jalur OSM otomatis, peringatan keluar jalur & percabangan, pengaturan GPS,
  animasi splash & transisi halaman.
- Prioritas terbuka: verifikasi di HP (offline, migrasi, batalkan unduhan, Gambar Jalur), bug keselamatan
  audit 01–08, cakupan area paket (P4), README yang masih menyebut MapLibre, dan keystore produksi.
  Rinciannya di `07-pekerjaan-terbuka.md`.

## Aturan wajib (ringkas; lengkapnya di `08-aturan-kerja.md`)

- Jangan ubah atau hapus folder `docs/`.
- Jangan commit atau push kecuali saya minta.
- Jangan sentuh, cetak, atau commit rahasia: `mapbox.env.json`, `android/key.properties`, `*.jks`, `*.keystore`.
- Build dan run selalu dengan `--dart-define-from-file=mapbox.env.json`. Tanpa itu, peta Mapbox mati.
- Data jalur harus koordinat asli (GPX/KML/OSM/survei). Jangan menjiplak garis dari gambar.
- Edit file dengan aman untuk UTF-8. PowerShell 5.1 `Get-Content` merusak karakter seperti `°` dan `→`.

## Setiap kali selesai mengubah sesuatu

1. Jalankan `flutter analyze` (harus bersih) dan `flutter test` (harus lulus). Perbarui golden hanya bila
   perubahan visual memang disengaja, dan periksa gambarnya dulu.
2. **Perbarui `.agent/`** pada sesi yang sama:
   - `06-riwayat-fitur.md`: tambahkan yang selesai, beri tanda **[tes]**, **[HP]**, atau **[belum]**.
   - `07-pekerjaan-terbuka.md`: hapus yang selesai, tambahkan temuan baru sesuai prioritas.
   - File topik yang terdampak (`02`/`03`/`04`/`05`) bila struktur, alur, atau perintah berubah.
   - `01-ringkasan-proyek.md` bila jumlah tes, ukuran APK, atau kondisi umum berubah.
   - Tanggal "Terakhir diperbarui" di `.agent/README.md`.
3. Laporkan ke saya:
   - apa yang diubah (dengan path file);
   - hasil analyze dan tes;
   - apa yang sudah dan belum diverifikasi di HP;
   - bagian `.agent/` mana yang diperbarui.

## Tugas

<tulis tugasnya di sini>
