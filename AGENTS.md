# AGENTS.md — RopReny Maps

Sebelum mengerjakan apa pun, **baca folder [`.agent/`](.agent/README.md)**: mulai dari `.agent/README.md`,
lalu `01-ringkasan-proyek.md`, `08-aturan-kerja.md`, `07-pekerjaan-terbuka.md`, dan `02-arsitektur.md`.
File itu menjelaskan posisi proyek, arsitektur, dan aturan wajib.

Setiap selesai mengubah kode, **perbarui `.agent/`** pada sesi yang sama:
`06-riwayat-fitur.md` (yang selesai), `07-pekerjaan-terbuka.md` (yang tersisa), file topik yang terdampak,
dan tanggal di `.agent/README.md`.

Aturan inti:
- Jangan ubah `docs/`.
- Jangan commit atau push tanpa diminta.
- Jangan sentuh atau mencetak `mapbox.env.json` dan kunci penandatanganan.
- Build/run dengan `--dart-define-from-file=mapbox.env.json`.
- Balas dalam Bahasa Indonesia.
