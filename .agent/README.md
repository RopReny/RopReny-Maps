# .agent — catatan kerja proyek RopReny Maps

Folder ini adalah **ingatan proyek**: tempat siapa pun (pengembang atau agen AI) melihat sampai mana
proyek ini, bagaimana bagian-bagiannya bekerja, dan apa yang belum selesai. Baca sebelum mengubah kode.

Terakhir diperbarui: **28 November 2026** (rombak desain seluruh aplikasi — lihat 06-riwayat-fitur.md).

## Urutan baca

| File | Isi |
|---|---|
| [01-ringkasan-proyek.md](01-ringkasan-proyek.md) | Aplikasi ini apa, teknologi, kondisi saat ini dalam satu halaman |
| [02-arsitektur.md](02-arsitektur.md) | Peta folder `lib/`, modul & provider penting |
| [03-peta-mapbox.md](03-peta-mapbox.md) | Mesin peta Mapbox, jenis peta, penanda pendaki, paket offline, migrasi peta lama |
| [04-data-jalur.md](04-data-jalur.md) | Katalog gunung & jalur, Lembah Ramma dari KML, jalur buatan pengguna, OSM |
| [05-build-tes-perangkat.md](05-build-tes-perangkat.md) | Perintah build/tes, token, ADB, jebakan alat yang sering muncul |
| [06-riwayat-fitur.md](06-riwayat-fitur.md) | Fitur yang sudah selesai, dikelompokkan per area |
| [07-pekerjaan-terbuka.md](07-pekerjaan-terbuka.md) | Yang belum selesai / belum diverifikasi, urut prioritas |
| [08-aturan-kerja.md](08-aturan-kerja.md) | Aturan dari pemilik proyek yang wajib dipatuhi |
| [PROMPT-CODEX.md](PROMPT-CODEX.md) | Prompt pembuka untuk agen Codex (salin di awal sesi). `AGENTS.md` di root memuat versi singkatnya. |

## Cara memperbarui

- Setelah menyelesaikan tugas, perbarui **06-riwayat-fitur.md** (yang selesai) dan **07-pekerjaan-terbuka.md**
  (yang tersisa), lalu tanggal di atas.
- Tulis fakta yang sudah diverifikasi. Bedakan jelas: *lulus tes*, *dicek di HP*, *belum diverifikasi*.
- Jangan salin kode panjang; tautkan ke file (`lib/...`).
- Daftar bug rinci ada di [`../audit-bug-2026-11-27.md`](../audit-bug-2026-11-27.md); di sini cukup ringkas & rujuk nomornya.
- Folder `docs/` (PRD, DESIGN, desain Stitch) **tidak boleh diubah** — lihat 08-aturan-kerja.md.
