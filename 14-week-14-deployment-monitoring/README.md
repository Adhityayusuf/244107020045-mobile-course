# Minggu 14 - Deployment & Monitoring

Minggu ini saya menyiapkan kandidat rilis beta dari pipeline yang sudah
jalan sejak minggu lalu: menaikkan build number, membangun AAB,
memasang lapisan monitoring (Crashlytics + Analytics), dan menuliskan
laporan rilis. Karena akun Play Console dan proyek Firebase belum
tersedia, saya mendokumentasikan keterbatasannya apa adanya dan
menyiapkan demonstrasi alternatif yang benar-benar saya jalankan.

**M.Adhitya Yusuf Al-Ayyubi — NIM 244107020045 — TI-2H**

## Peta folder

```text
14-week-14-deployment-monitoring/
├── README.md
├── docs/
│   └── release-report.md
└── screenshots/
    ├── 01-pengaturan-versi-monitoring.png
    ├── 02-umpan-balik-beta-terkirim.png
    └── 03-kandidat-beta-terminal.png
```

Perubahan kode minggu ini ada di project yang sama dengan minggu
sebelumnya (`12-week-12-testing-quality-assurance/week12_testing`),
karena workflow CI sudah menjalankannya.

## Kandidat rilis

| Item | Nilai |
|---|---|
| Versi | `1.0.0+3` (dinaikkan dari `1.0.0+2`) |
| Commit kandidat | `af3ecd9` |
| AAB | `app-release.aab` 57,4 MB |
| APK | `app-release.apk` 57,5 MB |
| Pemeriksaan | format 0 berubah, analyze bersih, 42 test lulus |

Bukti terminal keempat langkah di atas:

![Sesi terminal PowerShell: dart format 0 berubah, flutter analyze No issues found, flutter test 42 lulus, flutter build appbundle menghasilkan app-release.aab 57.4MB](screenshots/03-kandidat-beta-terminal.png)

## Yang saya pasang di aplikasi

Tiga berkas berubah:

1. **`lib/core/monitoring.dart` (baru)** — kelas `Monitoring` yang
   memanggil `Firebase.initializeApp()` lalu memasang error handler
   persis seperti jobsheet: `FlutterError.onError` ke
   `FirebaseCrashlytics.instance.recordFlutterFatalError`, dan
   `PlatformDispatcher.instance.onError` yang mencatat error fatal.
   Fungsi `logBetaFeedbackSent()` mencatat event `beta_feedback_sent`
   dengan parameter `screen_name=settings`.
2. **`lib/main.dart`** — `await Monitoring.init()` dipanggil paling
   awal, sebelum inisialisasi lain.
3. **`lib/pages/settings_page.dart`** — tiga tile baru di halaman
   Pengaturan: versi rilis (dari `package_info_plus`), status
   monitoring, dan tombol "Kirim umpan balik beta" yang memicu event.

Karena proyek Firebase belum ada, `Firebase.initializeApp()` gagal di
runtime. Saya tangkap kegagalannya: handler error tetap dipasang
(mencatat ke log lokal), statusnya ditampilkan jujur di Pengaturan, dan
aplikasi tetap jalan. Log lokal hanya menyimpan `jenis: tipe-error`
maksimum 50 entri — tanpa stack trace mentah, token, maupun data
pengguna.

## Hasil di aplikasi

Versi `1.0.0+3`, status monitoring, dan tombol umpan balik tampil di
Pengaturan:

![Halaman Pengaturan: versi rilis beta 1.0.0+3, status monitoring "Firebase belum dikonfigurasi (log lokal aktif)", dan tombol Kirim umpan balik beta](screenshots/01-pengaturan-versi-monitoring.png)

Setelah tombol umpan balik ditekan, muncul konfirmasi bahwa event
tercatat ke log lokal:

![Pengaturan setelah tombol umpan balik ditekan, snackbar "Umpan balik dicatat ke log lokal (Firebase belum dikonfigurasi)"](screenshots/02-umpan-balik-beta-terkirim.png)

## Distribusi: yang tersedia dan yang tidak

Jobsheet mengizinkan Internal testing (Play Console) atau Firebase App
Distribution. Kondisi saya:

| Layanan | Status |
|---|---|
| Google Play Console — Internal testing | Tidak tersedia (belum punya akun) |
| Firebase App Distribution | Tidak tersedia (belum punya proyek Firebase) |
| Perangkat Android fisik / emulator | Tidak ada yang terhubung ke `adb devices`, dan tidak ada AVD |

Karena itu **tidak ada AAB yang saya unggah ke track mana pun**, dan
tidak ada tautan tester yang bisa saya bagikan — saya tidak membuat
bukti distribusi yang tidak dilakukan.

Demonstrasi alternatif yang benar-benar saya jalankan:

1. AAB dan APK release dibangun penuh dari commit kandidat (bukti di
   screenshot terminal di atas). APK inilah jalur distribusi privat
   sementara: dikirim ke tester lewat kanal pribadi lalu dipasang
   manual (*sideload*).
2. Aplikasi dijalankan di Chrome 390×844 dan ketiga fitur rilis
   (versi, status monitoring, tombol umpan balik) diverifikasi —
   screenshot di bagian sebelumnya.
3. Event `beta_feedback_sent` dipicu sungguhan lewat tombol tersebut
   dan tercatat di log lokal aplikasi.

## Temuan dan keputusan

- Paket `firebase_core`, `firebase_crashlytics`, dan
  `firebase_analytics` ternyata **tidak** memaksa plugin
  google-services di level library, jadi build APK + AAB tetap hijau
  meski `google-services.json` belum ada. Artinya kode monitoring
  sudah siap tinggal menunggu `flutterfire configure`.
- Keputusan rilis: **ditahan**. Kandidat `1.0.0+3` siap secara teknis
  (pemeriksaan lulus, artefak jadi, kode monitoring terpasang), tetapi
  belum layak diperluas karena telemetri belum terhubung ke layanan
  dan belum ada bukti instalasi di perangkat nyata. Merilis tanpa
  keduanya berarti tidak bisa memantau crash tester.

Langkah lanjutan setelah akun tersedia: `flutterfire configure` →
build ulang → kirim satu error uji dan pastikan muncul di dashboard
Crashlytics dengan versi yang benar → unggah AAB ke Internal testing
→ rekam bukti instalasi per perangkat memakai template di laporan.

## Masalah yang ditemukan CI

Run #7 (commit `5fefb2a`) gagal di langkah `flutter build apk --release`.
Format, analyze, dan 42 test lulus; yang gagal task
`:firebase_core:lintVitalAnalyzeRelease` dengan pesan
`Unexpected failure during lint analysis` dan
`NoSuchMethodError: 'java.lang.Object java.util.List.removeLast()'` di
`JavaDocParser`. Itu bug lint AGP 9.3 saat memakai JDK 17 (issue Google
#522845800, baru diperbaiki di AGP 9.4.0-alpha07 dan belum di-backport ke
9.3.x), bukan error kode aplikasi.

Saya reproduksi di lokal dengan Flutter 3.50.3 + Temurin 17.0.21.1:
task yang sama gagal dengan stack trace yang sama. Dengan Temurin
21.0.13.1, `flutter build apk --release` (56,4 MB) dan
`flutter build appbundle --release` (57,1 MB) lulus. Perbaikannya:
`java-version` di workflow dinaikkan dari `17` ke `21`; tidak ada
pemeriksaan yang dihapus atau di-bypass.

## Laporan rilis

Bukti distribusi, hasil uji, temuan, dampak, keputusan, langkah
berikutnya, catatan penggunaan AI, dan refleksi tiga pertanyaan ada di
[`docs/release-report.md`](docs/release-report.md).

## Refleksi (ringkas)

- **Bukti sebelum memperluas distribusi:** pemeriksaan lulus pada
  commit kandidat, telemetri yang benar-benar terhubung (error uji
  terlihat di dashboard), dan bukti instalasi di perangkat nyata.
- **Menahan vs melanjutkan:** kesiapan teknis dibandingkan dengan
  kemampuan memantau. Lolos pemeriksaan tapi tidak bisa melihat crash
  = tetap ditahan.
- **Yang tidak perlu dikirim ke monitoring:** kredensial/token, email
  dan identitas pribadi, isi formulir/catatan pengguna, URL privat, dan
  stack trace mentah berisi nama pengguna.

## Menjalankan

```bash
cd 12-week-12-testing-quality-assurance/week12_testing
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test
flutter build appbundle --release
```

Build AAB tersimpan di `build/app/outputs/bundle/release/` — jangan
dibagikan publik, cukup ke tester yang diundang.
