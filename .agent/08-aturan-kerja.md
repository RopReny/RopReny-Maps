# 08 · Aturan kerja (dari pemilik proyek)

Wajib dipatuhi oleh siapa pun yang mengubah proyek ini.

## Larangan

- **Jangan ubah atau hapus folder `docs/`** (PRD, DESIGN, desain Stitch).
- **Jangan commit atau push** kecuali pemilik meminta secara eksplisit.
- **Jangan masukkan rahasia ke git**: `mapbox.env.json` (token Mapbox), `android/key.properties`, `*.jks`,
  `*.keystore` — semuanya sudah di `.gitignore`. Jangan pernah mencetak token di log/chat.
- **Privasi**: jangan sertakan lokasi, email, atau data pribadi pemilik dalam permintaan ke layanan luar.
- KML/GPX dari Wikiloc adalah karya orang lain — jangan didistribusikan publik tanpa atribusi/izin.
- Jangan mengendalikan HP pengguna lewat ADB saat ia sedang memakai aplikasi lain.

## Cara kerja yang diharapkan

- Komunikasi dengan pemilik dalam **Bahasa Indonesia**; teks UI & penamaan kode juga Bahasa Indonesia.
- Data jalur harus **koordinat asli** (GPX/KML/OSM/survei). Jangan menjiplak garis dari gambar/screenshot —
  jalur yang meleset menyesatkan pendaki dan memicu alarm palsu.
- Setelah perubahan: `flutter analyze` bersih + `flutter test` lulus, build APK dengan token, pasang ke HP bila tersambung.
- Laporkan jujur: bedakan yang lulus tes, yang dicek di HP, dan yang belum diverifikasi.
- Perbarui folder `.agent/` setiap menyelesaikan pekerjaan (lihat README folder ini).
