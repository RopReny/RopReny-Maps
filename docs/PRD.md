# PRD Aplikasi Peta Pendakian Offline — JejakGunung

Versi: 20 November 2026
Folder project: RopReny Maps
Desain UI: Google Stitch, project "JejakGunung Hiking App" (layar 01–19)

## Ringkasan produk

Aplikasi mobile navigasi pendakian yang tetap berfungsi penuh tanpa sinyal: peta, jalur, posisi GPS, kompas, dan rekam jejak semuanya tersimpan di perangkat. Nama kerja: **JejakGunung**.

**Masalah.** Sebagian besar jalur pendakian di Indonesia tidak punya sinyal seluler setelah basecamp. Aplikasi peta umum seperti Google Maps tidak menampilkan jalur setapak, kontur, maupun pos pendakian, dan sering gagal memuat peta saat offline. Akibatnya pendaki bergantung pada ingatan, penanda jalur yang rusak, atau porter.

**Solusi.** Pendaki mengunduh paket peta satu gunung (peta dasar, kontur, semua jalur resmi, pos, sumber air, prakiraan cuaca) selagi masih ada internet. Di jalur, aplikasi memakai GPS ponsel, yang tetap bekerja tanpa sinyal seluler, untuk menunjukkan posisi, arah, jarak ke pos berikutnya, dan peringatan bila keluar jalur. Data yang direkam di gunung disinkronkan setelah kembali ke area bersinyal.

## Tujuan, non-tujuan, dan metrik

Tujuan utama: pendaki bisa tahu posisinya dan arah jalur yang benar kapan pun, tanpa sinyal.

**Tujuan**

- Semua fitur navigasi inti berjalan 100% offline setelah paket peta diunduh.
- Rekam jejak 10 jam tidak menghabiskan lebih dari 25% baterai.
- Pengguna baru bisa mengunduh peta satu gunung dan mulai navigasi dalam waktu kurang dari 3 menit.

**Non-tujuan (versi pertama)**

- Bukan media sosial pendaki; fitur feed, like, dan chat tidak dibuat.
- Tidak ada komunikasi tanpa sinyal (mesh, satelit, SOS ke tim SAR).
- Tidak menyediakan pemesanan tiket SIMAKSI atau porter.
- Peta 3D belum dibuat (direncanakan nanti; pemilih jenis peta disiapkan agar opsi 3D bisa ditambahkan).

**Metrik keberhasilan**

| Metrik | Target |
| --- | --- |
| Sesi navigasi yang selesai tanpa crash | ≥ 99% |
| Akurasi posisi di jalur terbuka | ≤ 10 m |
| Waktu buka peta offline | < 2 detik |
| Pengguna yang mengunduh minimal 1 paket peta | ≥ 70% dari pengguna terdaftar |
| Rating toko aplikasi | ≥ 4,5 |

## Target pengguna

| Persona | Profil | Kebutuhan utama |
| --- | --- | --- |
| Pendaki pemula | Mahasiswa, 18–25 tahun, 1–3 pendakian per tahun, ikut rombongan | Tidak tersesat, tahu jarak dan estimasi waktu ke pos |
| Pendaki rutin | Pekerja muda, mendaki tiap 1–2 bulan, kadang solo | Rekam jejak, statistik, simpan dan bagikan rute |
| Ketua rombongan / guide | Memimpin 5–15 orang | Pantau titik kumpul, catat waypoint bahaya, ekspor GPX |
| Pengelola basecamp (fase lanjut) | Petugas taman nasional / basecamp | Perbarui status jalur dan info sumber air |

## User stories utama

1. Sebagai pendaki, saya ingin mengunduh peta satu gunung di rumah agar bisa dipakai di jalur tanpa sinyal.
2. Sebagai pendaki, saya ingin membandingkan beberapa jalur menuju puncak yang sama agar bisa memilih jalur yang sesuai kemampuan.
3. Sebagai pendaki, saya ingin merencanakan naik lewat satu jalur dan turun lewat jalur lain (lintas jalur).
4. Sebagai pendaki, saya ingin melihat posisi saya di atas jalur dan kontur, plus kompas mini di layar peta, agar tahu sedang di mana dan menghadap ke mana.
5. Sebagai pendaki, saya ingin tahu jarak, beda ketinggian, dan estimasi waktu ke pos berikutnya.
6. Sebagai pendaki, saya ingin diberi peringatan saat keluar jalur lebih dari 50 m dan saat mendekati percabangan jalur.
7. Sebagai pendaki, saya ingin merekam jejak perjalanan agar bisa kembali lewat rute yang sama (backtrack).
8. Sebagai pendaki, saya ingin menandai titik penting (sumber air, percabangan, area camp) dengan foto dan catatan, meski offline.
9. Sebagai pendaki, saya ingin melihat prakiraan cuaca basecamp dan puncak yang tersimpan offline.
10. Sebagai pendaki, saya ingin melihat koordinat saya dalam format yang bisa dibacakan ke petugas SAR.
11. Sebagai pendaki, saya ingin data rekaman otomatis tersinkron ke akun saat kembali bersinyal.
12. Sebagai ketua rombongan, saya ingin mengekspor dan mengimpor rute dalam format GPX.

## Kebutuhan fungsional

| Fitur | Deskripsi | Offline? | Prioritas |
| --- | --- | --- | --- |
| Paket peta per gunung | Unduh peta dasar (tile vektor), kontur, semua jalur, dan POI satu gunung dalam satu paket; tampilkan ukuran sebelum unduh; hapus dan perbarui paket | Unduh perlu internet, pemakaian offline | MVP |
| Jenis peta Standar / Satelit | Peta standar (terang, hill shading, kontur) sebagai default; peta satelit sebagai paket unduhan terpisah karena ukurannya besar | Ya, setelah diunduh | MVP (standar), Lanjutan (satelit) |
| Posisi GPS di peta | Titik biru, arah hadap, akurasi (radius), ketinggian (GPS + barometer bila ada) | Ya | MVP |
| Kompas | Layar kompas khusus dari magnetometer: arah mata angin, derajat (azimut), arah dan jarak ke pos/waypoint tujuan, kunci arah, ajakan kalibrasi. Ditambah kompas mini yang selalu tampil di layar peta: utara, derajat, penanda arah tujuan; ketuk untuk berganti mode peta utara-di-atas / ikuti arah hadap; tekan lama untuk membuka layar Kompas | Ya, sepenuhnya | MVP |
| Multi-jalur | Satu gunung punya beberapa jalur dari basecamp berbeda menuju puncak yang sama. Setiap jalur punya warna dan huruf (A, B, C). Perbandingan jalur (jarak, waktu, kesulitan, sumber air, basecamp, status), titik temu jalur, ruas jalur bersama | Ya | MVP |
| Rencana lintas jalur | Pilih "naik lewat" dan "turun lewat" jalur berbeda, dengan peringatan basecamp turun yang berbeda | Ya | Lanjutan |
| Info jalur & pos | Daftar pos, jarak, elevasi, estimasi waktu naik/turun, profil elevasi per jalur | Ya | MVP |
| Rekam jejak (track) | Rekam rute di latar belakang dengan layar mati, jeda/lanjut, statistik jarak/waktu/naik-turun | Ya | MVP |
| Peringatan keluar jalur | Getar + suara bila jarak ke jalur > ambang (default 50 m, bisa diatur 20–100 m) | Ya | MVP |
| Peringatan percabangan | Notifikasi sebelum percabangan (default 200 m) dengan arah yang benar sesuai jalur aktif; peringatan bila masuk jalur yang salah, terutama saat turun | Ya | MVP |
| Waypoint pribadi | Tandai titik dengan kategori, catatan, dan foto | Ya | MVP |
| Prakiraan cuaca | Prakiraan per jam 3–7 hari untuk basecamp dan puncak, diunduh bersama paket peta dan diperbarui saat ada sinyal; tampilkan "diperbarui X jam lalu" | Cache terakhir | Lanjutan |
| Tren tekanan udara | Untuk HP dengan barometer: peringatan bila tekanan turun cepat (tanda cuaca memburuk) | Ya | Lanjutan |
| Backtrack | Panduan kembali mengikuti jejak yang sudah direkam | Ya | Lanjutan |
| Info darurat | Koordinat (desimal & DMS), telepon basecamp/112, kirim lokasi via SMS bila ada sinyal sedikit | Sebagian | Lanjutan |
| Ringkasan pendakian | Statistik setelah selesai rekam, grafik elevasi, daftar waypoint, simpan ke riwayat | Ya | Lanjutan |
| Sinkronisasi akun | Unggah track & waypoint saat online, antrean otomatis | Antre offline | Lanjutan |
| Impor/ekspor GPX | Berbagi rute dengan aplikasi lain atau anggota rombongan | Ya | Lanjutan |
| Status jalur dari pengelola | Info jalur tutup, cuaca, kuota | Cache terakhir | Fase 3 |
| Peta 3D | Tampilan medan 3D | Ya | Nanti (belum dikerjakan) |

## Daftar layar dan alur navigasi (sesuai desain Stitch)

**Alur 1: Pertama kali buka**
- 01 Onboarding 1 → "Lanjut" → 02
- 02 Onboarding 2 → "Lanjut" → 03
- 03 Izin Lokasi → "Izinkan Lokasi" → 04 ("Lewati" di 01–03 juga → 04)

**Alur 2: Persiapan sebelum mendaki (butuh internet)**
- 04 Pilih Gunung → ketuk kartu gunung → 05; "Unduh Peta" → progres unduhan di kartu
- 05 Detail Gunung → ketuk kartu jalur → 06; "Bandingkan Jalur" → 07; "Rencanakan Naik–Turun" → 08; "Mulai Navigasi" → 09
- 06 Detail Jalur → "Pilih Jalur Ini" → 09
- 07 Bandingkan Jalur → "Pilih" pada kolom jalur → 06
- 08 Rencana Pendakian → "Simpan & Mulai Navigasi" → 09

**Alur 3: Di gunung (offline)**
- 09 Peta – Navigasi (layar utama)
  - kompas mini → ketuk: ganti mode rotasi; tekan lama → 13
  - tombol layer → 10
  - "Tandai" → 11
  - kartu "Menuju Pos X" → 14
  - chip cuaca → 15
  - "SOS" → 16
  - tekan lama tombol rekam ("Selesai Rekam") → 17
- 10 Jenis Peta (bottom sheet) → "Terapkan" → 09
- 11 Tandai Titik (bottom sheet) → "Simpan Titik" → 09 + toast "Titik tersimpan"
- 12 Peta – Peringatan (state dari 09: percabangan / salah jalur / keluar jalur) → "Arahkan Kembali" → 09
- 13 Kompas → kembali → 09
- 14 Jalur → kembali → 09
- 15 Cuaca → kembali → 09
- 16 Darurat → kembali → 09

**Alur 4: Setelah mendaki**
- 17 Ringkasan Pendakian → "Simpan ke Riwayat" → 18
- 18 Saya → ikon gear → 19; ketuk item riwayat → 17
- 19 Pengaturan → kembali → 18

**Bottom navigation** (di 09, 13, 14, 15, 18): Peta → 09, Jalur → 14, Kompas → 13, Cuaca → 15, Saya → 18.

## Design system (ringkas — rincian di DESIGN.md)

- Tema terang: latar putih #FFFFFF, kartu #F4F6F8, border #E3E7EC.
- Primer navy #1E3A5F; aksen oranye #F57C00 (rekam, target, peringatan); merah #D32F2F hanya untuk SOS; hijau hanya untuk status kecil.
- Warna jalur: A navy #1E3A5F, B ungu #7B4FB8, C teal #00838F, selalu disertai huruf A/B/C.
- Sudut kartu 16 px, target sentuh minimal 56 px, tanpa efek glow.
- Seluruh teks UI dalam bahasa Indonesia.

## Kebutuhan non-fungsional

Prinsip utamanya offline-first: aplikasi menganggap internet tidak ada, lalu memanfaatkannya hanya bila tersedia.

- **Offline-first.** Semua data navigasi dibaca dari database lokal. Panggilan jaringan tidak boleh memblokir layar.
- **Baterai.** Interval GPS adaptif (misalnya setiap 5 detik saat bergerak, lebih jarang saat diam), mode hemat baterai, mode gelap opsional.
- **Penyimpanan.** Satu paket gunung standar ditargetkan di bawah 50 MB. Tampilkan total ruang terpakai.
- **Rekam di latar belakang.** Tracking tetap jalan saat layar mati, memakai foreground service di Android dan background location di iOS. Data ditulis bertahap agar tidak hilang bila aplikasi tertutup paksa.
- **Akurasi.** Tampilkan radius akurasi; saring titik GPS yang melompat.
- **Ketahanan.** Tombol besar yang bisa dipakai dengan sarung tangan, kontras tinggi di bawah terik matahari.
- **Kompatibilitas.** Android 8+ (prioritas) dan iOS 14+.
- **Privasi.** Lokasi tidak dikirim ke server tanpa persetujuan. Track bersifat privat secara default.

## Arsitektur & stack teknis

Semua yang dibutuhkan saat mendaki ada di HP; server hanya dipakai sebelum dan sesudah pendakian.

```
[ Di HP — bekerja tanpa sinyal ]
  Aplikasi Flutter (peta, info jalur, kompas, rekam jejak, peringatan, waypoint)
     ▲ posisi/arah                ▲ baca
  Sensor HP (GPS, kompas,      Penyimpanan lokal
  barometer)                   (paket peta MBTiles/PMTiles, SQLite)
                                  ▲
                               Modul sinkron (antre data "pending")
                                  │  hanya saat online
[ Server — butuh internet ]       ▼
  Backend API (Laravel/Node.js + PostgreSQL/PostGIS)
  Penyimpanan paket peta + cache cuaca per gunung
```

| Lapisan | Pilihan yang disarankan | Alasan |
| --- | --- | --- |
| Aplikasi mobile | Flutter | Satu kode untuk Android dan iOS |
| Navigasi | go_router | Alur layar 01–19 + bottom navigation |
| Mesin peta | MapLibre GL (`maplibre_gl`) atau `flutter_map` | Gratis, mendukung tile vektor offline |
| Format peta offline | MBTiles atau PMTiles (satu file per gunung) | Mudah diunduh, disimpan, dihapus |
| Sumber data | OpenStreetMap (jalur, POI), DEM SRTM/DEMNAS untuk kontur dan elevasi | Gratis; DEMNAS lebih detail untuk Indonesia |
| Sensor | `geolocator` + foreground service, `flutter_compass`, `sensors_plus` (barometer) | Tracking latar belakang, kompas, tekanan udara |
| Database lokal | SQLite (`drift` atau `sqflite`) | Query jalur dan track offline |
| Backend | Laravel atau Node.js + PostgreSQL/PostGIS | Query geospasial |
| Pembuat paket peta | Planetiler / tippecanoe + gdal | Mengubah OSM + DEM jadi file tile per gunung |
| Data cuaca | Open-Meteo (tanpa API key) atau data terbuka BMKG | Diambil backend secara berkala, disimpan sebagai cache |

## Model data inti

| Entitas | Atribut utama | Disimpan di |
| --- | --- | --- |
| Gunung | id, nama, provinsi, ketinggian puncak, versi paket, ukuran paket | Lokal + server |
| Basecamp | id, gunung_id, nama, desa, koordinat, kontak | Lokal + server |
| Jalur | id, gunung_id, basecamp_id, nama, kode (A/B/C), warna, geometri (LineString), panjang, kesulitan, status | Lokal + server |
| Ruas jalur | id, geometri, panjang — ruas yang bisa dipakai lebih dari satu jalur | Lokal + server |
| Jalur_ruas | jalur_id, ruas_id, urutan — relasi jalur ke ruas (ruas bersama setelah titik temu) | Lokal + server |
| Titik temu | id, gunung_id, koordinat, daftar jalur yang bertemu | Lokal + server |
| Pos / POI | id, jalur_id, jenis (pos, sumber air, camp, puncak), koordinat, elevasi, urutan | Lokal + server |
| Cuaca cache | gunung_id, lokasi (basecamp/puncak), waktu ambil, data prakiraan (JSON) | Lokal + server |
| Track | id, user_id, gunung_id, jalur_naik_id, jalur_turun_id, waktu mulai/selesai, jarak, elevasi naik/turun, status sinkron | Lokal, lalu server |
| Titik track | track_id, lat, lon, elevasi, akurasi, waktu | Lokal, lalu server |
| Waypoint | id, user_id, koordinat, kategori, catatan, path foto, status sinkron | Lokal, lalu server |
| Pengguna | id, nama, email, kontak darurat | Server (cache lokal) |

Kolom `status sinkron` (pending, synced, failed) adalah kunci pola offline-first: data dibuat lokal dahulu, lalu dikirim saat online.

## Risiko, asumsi, dan pertanyaan terbuka

| Risiko | Dampak | Mitigasi |
| --- | --- | --- |
| Data jalur OSM tidak lengkap atau keliru | Pendaki diarahkan ke jalur salah | Mulai dari 3–5 gunung yang diverifikasi sendiri (survei GPS), beri label "terverifikasi" |
| Salah turun di percabangan | Pendaki tiba di basecamp yang salah / tersesat | Peringatan percabangan dan salah jalur berdasarkan jalur aktif |
| Baterai cepat habis | Navigasi mati di tengah jalur | GPS adaptif, mode hemat, sarankan powerbank di onboarding |
| OS mematikan aplikasi di latar belakang (Xiaomi/Oppo/Vivo) | Track terputus | Foreground service, panduan whitelist baterai per merek |
| Akurasi GPS buruk di hutan lebat / lembah | Posisi melompat, peringatan palsu | Filter titik, ambang peringatan yang bisa diatur |
| Ukuran & lisensi peta satelit | Paket besar, batasan penyimpanan offline | Satelit sebagai unduhan terpisah, cek lisensi sumber citra |
| Lisensi data peta | Masalah hukum | Gunakan OSM (ODbL) dengan atribusi; cek lisensi DEM |

**Asumsi**

- GPS ponsel bekerja tanpa sinyal seluler (A-GPS hanya lebih lambat saat cold start).
- Pengguna sempat mengunduh paket peta sebelum berangkat.

**Pertanyaan terbuka**

- Gunung mana saja yang jadi target awal?
- Apakah ini proyek skripsi, portofolio, atau produk komersial?
- Apakah perlu fitur berbagi lokasi rombongan saat ada sinyal tipis?

## Roadmap

MVP difokuskan ke satu gunung dulu dan wajib lolos uji lapangan sebelum fitur lanjutan dikerjakan. Durasi adalah perkiraan untuk 1–2 developer.

| Fase | Perkiraan | Isi | Gerbang untuk lanjut |
| --- | --- | --- | --- |
| Fase 0 · Data | 2–3 minggu | Pilih 3 gunung awal, verifikasi jalur, pipeline paket peta | Paket 1 gunung bisa dibuka offline |
| Fase 1 · MVP | 6–8 minggu | Semua layar (data dummy dulu), peta offline + GPS + kompas mini, multi-jalur, info jalur, rekam jejak, waypoint, peringatan keluar jalur & percabangan | Uji lapangan di 1 pendakian nyata |
| Fase 2 · Lanjutan | 4–6 minggu | Backtrack, darurat, sinkron akun, GPX, prakiraan cuaca, peta satelit, lintas jalur | Beta tertutup 20–50 pendaki |
| Fase 3 · Ekosistem | Berkelanjutan | Status jalur dari pengelola, tambah gunung, lokasi rombongan, peta 3D | — |
