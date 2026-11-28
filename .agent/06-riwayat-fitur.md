# 06 · Riwayat fitur yang sudah selesai

Keterangan verifikasi: **[tes]** lulus tes otomatis · **[HP]** dicek di ponsel lewat ADB/screenshot ·
**[belum]** belum diverifikasi di ponsel.

## Peta
- **[tes]** Instalasi baru dengan penyimpanan kosong: seluruh katalog berstatus belum diunduh, paket Satelit/3D kosong, total 0 MB, dan inisialisasi tidak meminta unduhan. Dicakup di `test/peta_offline_test.dart`.
- Zoom minimum Navigasi dan Gambar Jalur diturunkan dari 10 ke 4 untuk melihat antarpulau. **[tes]** Analyzer bersih, 129 tes lulus. **[HP]** APK terpasang, zoom keluar pada Peta Navigasi menampilkan Ternate dan Papua dalam satu layar. **[belum]** Nilai zoom persis dan batas pada Gambar Jalur belum diperiksa di HP.
- APK rilis dengan token dipasang sebagai pembaruan. Setelah unduhan Standar Gunung Klabat, menu Ganti Peta menampilkan “Peta dasar · offline” **[HP]**.
- Mapbox untuk semua jenis peta: Standar (Outdoors), Satelit, 3D (terrain + langit) dipisah **[tes][HP: Satelit/3D]**
- Paket offline per gunung: Standar `std-` & Satelit/3D `sat-`; unduh, hapus, **batalkan** **[tes][belum di HP]**
- Banner wajib unduh peta offline (melayang di atas peta) **[tes]**
- Migrasi: hapus peta lama MapLibre/OSM sekali, hasil ditampilkan di Pengaturan **[tes][belum di HP]**
- MapLibre dihapus dari proyek; APK 159 → 130 MB **[tes]**
- Layar Gambar Jalur pindah ke Mapbox **[tes: analyzer][belum di HP]**
- Penanda pendaki 3D buatan sendiri, 360° (24 arah), 8 bingkai langkah, meluncur halus, ekor jejak ke kaki **[tes][HP]**
- Titik lokasi bawaan & lingkaran biru dihapus **[HP]**
- Ganti peta (gunung lain) lewat ketuk logo/judul "Peta Navigasi" **[tes]**
- Peta dibuat ulang saat gunung berganti (dulu batas & titik tetap gunung lama) **[tes]**

## Rekam jejak & navigasi
- Garis jejak tersambung untuk langkah pelan (jarak dari titik jejak terakhir, ambang 2–6 m) **[tes]**
- GPS lemah (≤120 m) tetap digambar tetapi tidak dihitung jarak/elevasi/puncak **[tes]**
- Sensor berhenti saat app di latar kecuali merekam **[tes]**
- Peringatan keluar jalur (ambang dari Pengaturan) & percabangan **[tes]**

## Jalur & data
- Lembah Ramma: 3 jalur dari KML (generator di `tool/`) **[tes]**
- Jalur buatan sendiri (GPX/KML, rekaman, gambar), Perbarui Jalur, Kelola Titik, Jalur OSM otomatis **[tes]**
- Titik tandaan per gunung, hapus/urungkan, muncul di urutan pos ("Tandaanmu"), Jadikan pos **[tes]**
- Pilih Gunung: filter per pulau (sheet gaya pengaturan), tanpa opsi "Semua" **[tes]**

## Pengaturan
- Interval GPS (label = angka yang dipakai: Hemat 5 dtk/3 m, Presisi 2/1, Super hemat 30/15) **[tes]**
- Perubahan tersimpan otomatis; status sensor nyata (kompas/barometer); UTM tampil di Darurat **[tes]**
- Ukuran penyimpanan = ukuran paket nyata (bukan "/2 GB" palsu) **[tes]**
- Tampilan ulang gaya daftar berkelompok (28 Nov 2026): label seksi kecil, grup putih bergaris tipis, catatan kaki;
  tanpa ikon hiasan, tanpa tombol Simpan (kembali lewat app bar); interval GPS jadi daftar pilihan bercentang;
  hapus paket satelit kini juga minta konfirmasi. Golden `19_pengaturan` diperbarui **[tes][belum di HP]**

## Tampilan & animasi
- **Rombak desain seluruh aplikasi (28 Nov 2026)** — bahasa visual "daftar berkelompok" yang bersih, menyimpang
  bebas dari `docs/DESIGN.md` atas persetujuan pemilik (docs tidak diubah). **[tes][belum di HP]**
  - Fondasi: komponen bersama baru `lib/core/widgets/daftar_grup.dart` (`LabelSeksi`, `JudulSeksi`, `GrupDaftar`,
    `BarisDaftar`, `BarisNilai`, `DeretAngka`, `CatatanGrup`); kartu putih bergaris tanpa bayangan; label tanpa
    huruf kapital; chip status = titik warna + teks; tombol tanpa ikon/bayangan; navy untuk aktif, oranye hanya
    merek & peringatan; tab bawah berindikator navy.
  - Dibuang: label kapital (JARAK, RUTE TERPILIH…), eyebrow/badge berlebih, ikon hiasan di kartu angka, subjudul
    gaya brosur, kartu bertumpuk, blok navy/oranye, foto stok dekoratif (cuaca kabut, zona hutan), ilustrasi
    onboarding berlabel palsu, klaim palsu ("Tingkat Rekomendasi 94%", "±38 km jalan darat", suhu 14°C/8°C tetap).
  - Layar ditulis ulang: Saya, Ringkasan, Cuaca, Darurat, Pilih/Detail Gunung, tab Jalur, Detail/Bandingkan/
    Rencana Jalur, Perlengkapan, Onboarding, Izin Lokasi, Kompas, panel Peta Navigasi; Peringatan & sheet peta
    dirapikan (warna merah/oranye peringatan dipertahankan karena bermakna).
  - Hapus paket Satelit di Pengaturan kini minta konfirmasi; tombol Simpan di Pengaturan dihapus (auto-simpan).
  - Tes disesuaikan dengan teks baru; `tapSetelahScroll` kini menggulir ke atas bila target tak ketemu; tes
    "Tandai titik" memaku jam pagi & menunggu simpan DB selesai (sebelumnya rapuh saat dijalankan sore hari).
- Splash: logo tergambar → membuka lewat lingkaran dari tengah, aplikasi "mendarat" **[tes][HP]**
- Transisi halaman geser+pudar, pindah tab memudar (kecuali tab Peta) **[tes]**
- Tarik-untuk-segarkan + animasi "pantul" setelah selesai **[tes]**
