# 05 · Build, tes & perangkat

Lingkungan pengembang: **Windows 11**, PowerShell 5.1 (utama) + Git Bash. HP uji pengguna: Android
(serial ADB `RRCX803ZSGH`), package `com.ropreny.ropreny_maps`.

## Perintah

```powershell
flutter analyze
flutter test                                   # ±40 detik, 130 tes
flutter test test/screenshots_test.dart --plain-name 09_peta_navigasi --update-goldens
flutter run --dart-define-from-file=mapbox.env.json
flutter build apk --release --dart-define-from-file=mapbox.env.json
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

**Tanpa `--dart-define-from-file`** aplikasi tetap jalan tetapi peta Mapbox mati (Satelit/3D "Tidak Tersedia",
peta hanya skematik). Build pertama dengan Mapbox ±5 menit; peringatan Kotlin `warning:` dari plugin Mapbox
bertanda `exception:` itu **normal**, bukan error.

## Tes

- Helper: `pumpApp(tester, lokasi:, tambahan: [overrides])`, `tapSetelahScroll`, `loadAppFonts`
  ([`test/helpers/test_app.dart`](../test/helpers/test_app.dart)); layanan tiruan di `fakes.dart`
  (`FakeLokasiService.kirim()`, `setelanTerakhir`, `FakeOfflineService`, peta tiruan).
- Golden ada di `test/goldens/` (layar 01–21 + splash). Perbarui hanya bila perubahan visual memang disengaja,
  dan lihat hasilnya (Read PNG) sebelum menerima.
- Ukuran layar ponsel: set `physicalSize = Size(412, 915) * 2.625` di `setUp`.
- Jam tetap: override `jamSekarangProvider`/`matahariProvider` agar tes tak bergantung jam.

## Jebakan yang sudah pernah terjadi

| Masalah | Solusi |
|---|---|
| PowerShell 5.1 `Get-Content -Raw` + tulis ulang merusak UTF-8 (`°` → `Â°`) | edit pakai tool Edit atau Python `encoding='utf-8'`; perbaikan: decode balik cp1252→utf-8 |
| PowerShell gagal mem-parse `python -c "..."` berisi kutip | tulis skrip ke folder scratch lalu jalankan, atau pakai Git Bash heredoc |
| `flutter test` mati di tengah → `build/native_assets/windows/sqlite3.dll` terkunci (PathExistsException) | `Stop-Process flutter_tester` lalu hapus dll |
| Tes menggantung saat menunggu Completer/aliran nyata di `testWidgets` (fake async) | pakai `test()` biasa + `ProviderContainer`, atau `tester.runAsync` |
| Dua insert DB dalam satu `runAsync` → macet | pecah jadi beberapa `runAsync` |
| `flutter test ... \| Select-Object` menahan output saat macet | jalankan `Start-Process` dengan redirect ke file + `WaitForExit(timeout)` |
| Golden 09 kadang beda sedikit saat suite penuh (lihat audit) | jalankan ulang; selidiki sebelum update |

## Mengecek di HP lewat ADB

- Screenshot: `adb shell screencap -p /sdcard/x.png` lalu `adb pull` (jangan redirect `exec-out` di PowerShell — biner rusak).
- Elemen UI: `adb shell uiautomator dump` → cari `content-desc`/`bounds`, lalu `adb shell input tap X Y`.
- **Jangan mengendalikan HP saat pengguna sedang memakainya** (pernah terjadi: aplikasi lain sedang terbuka).
  Cek dulu dengan screenshot; bila bukan RopReny Maps, berhenti dan minta pengguna.
- APK rilis tidak `debuggable` → `run-as` tidak bisa membaca folder aplikasi.
