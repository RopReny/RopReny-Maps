# 02 · Arsitektur

## Peta folder `lib/`

```
lib/
  main.dart            token Mapbox, migrasi peta lama, ProviderScope
  app.dart             MaterialApp.router + SplashGerbang (animasi logo)
  core/
    geo/               LatLon, Geo (jarak, bearing, proyeksi ke garis, DMS/UTM), matahari
    gpx/               baca GPX/KML (BacaBerkasJalur), sederhanakan lintasan
    router/            routes.dart, app_router.dart
    sensors/           GPS (SetelanGps), kompas, barometer, baterai
    theme/             warna, tipografi, spasi, transisi halaman (transisi_halus.dart)
    widgets/           main_shell (tab + fade), splash_logo, tarik_segarkan, app bar, kartu, chip,
                       daftar_grup (komponen "daftar berkelompok" — dipakai hampir semua layar)
  data/
    db/                drift: database.dart (+ .g.dart)
    katalog/           katalog.dart, katalog_peta_dasar.dart, katalog_lembah_ramma.dart (GENERATED), kontak_darurat
    models/            gunung.dart, jalur.dart (Jalur, PosPendakian, JenisPos)
    jalur_pengguna.dart  jalur buatan pengguna (DrafJalur, PosBaru, estimasi waktu)
    providers.dart     provider data inti + DaftarGunungNotifier (status paket offline Standar)
  features/
    peta/              layar Peta Navigasi, layar penuh, peringatan; map/ = mesin peta & offline (lihat 03)
    jalur/             tab Jalur, detail/bandingkan/rencana jalur, tambah/perbarui/gambar jalur, OSM otomatis
    navigasi/          rekaman_notifier (rekam jejak), navigasi_provider (pos berikut, peringatan),
                       sensor_providers, tujuan_provider (navigasi ke titik / TracBack), pengawas_keselamatan
    gunung/            Pilih Gunung (filter per pulau), Detail Gunung (paket offline)
    cuaca/ darurat/ kompas/ persiapan/ pendakian/ (ringkasan) profil/ (Saya, Pengaturan) onboarding/
tool/                  skrip Python generator data (baca_kml.py, buat_lembah_ramma.py)
test/                  17 file tes + goldens/ + helpers/ (pumpApp, fakes)
```

## Provider penting

| Provider | Peran |
|---|---|
| `gunungDiPetaProvider` (jalur/rencana_state) | gunung yang sedang tampil di Peta/Jalur/Cuaca/Darurat |
| `rencanaProvider`, `gunungPetaProvider` | rencana jalur naik/turun; gunung yang dibuka tanpa jalur |
| `jalurAktifProvider`, `navigasiProvider`, `peringatanProvider` | navigasi berjalan & alarm |
| `rekamanProvider` | rekam jejak (garis `jejak`, statistik, GPS lemah ≤120 m tetap digambar) |
| `posisiProvider`, `arahProvider`, `ketinggianProvider` | sensor (mati saat app di latar kecuali merekam) |
| `daftarGunungProvider` | katalog + status paket Standar offline |
| `paketSatelitProvider` (peta/map/satelit_offline) | status paket Satelit & 3D offline |
| `lapisanPetaProvider` | jenis peta (disimpan di prefs `peta.jenis`) & lapisan |
| `pengaturanProvider` | interval GPS, ambang keluar jalur, format koordinat (auto-simpan) |
| `petaBuilderProvider`, `gambarPetaBuilderProvider` | pembuat widget peta; di-override peta tiruan di tes |

## Pola yang dipakai

- Layanan platform di balik interface + provider → bisa di-override di tes (`test/helpers/fakes.dart`).
- Drift stream untuk data DB (tak perlu invalidate manual).
- Riverpod 3: provider yang tak didengar di-*pause* → jangan `await provider.future` yang tak didengarkan.
