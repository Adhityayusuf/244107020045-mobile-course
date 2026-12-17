# Laporan Rilis Beta — Minggu 14 (Deployment & Monitoring)

- **Nama:** M.Adhitya Yusuf Al-Ayyubi
- **NIM:** 244107020045
- **Kelas:** TI-2H
- **Institusi:** Politeknik Negeri Malang

## 1. Kandidat rilis

| Item | Nilai |
|---|---|
| Versi aplikasi | `1.0.0+3` (versi 1.0.0, build number 3) |
| Commit kandidat | `af3ecd9` — `feat(week14): kandidat beta 1.0.0+3 ...` |
| Branch | `main` |
| Artefak AAB | `build/app/outputs/bundle/release/app-release.aab` (57,4 MB) |
| Artefak APK | `build/app/outputs/flutter-apk/app-release.apk` (57,5 MB) |
| Pipeline CI | `.github/workflows/flutter-ci.yml` (run #5 sukses sebelum dependensi Firebase; run #7 pada `5fefb2a` gagal karena bug lint AGP 9.3 + JDK 17, lalu diperbaiki ke Temurin 21) |

Naikkan build number untuk setiap unggahan baru. Kandidat ini dikaitkan
dengan commit `af3ecd9` di branch `main`; AAB dan APK di atas dibangun dari
commit tersebut secara lokal.

## 2. Hasil pemeriksaan (commit kandidat)

```text
dart format --output=none --set-exit-if-changed lib test
  → Formatted 49 files (0 changed)
flutter analyze --fatal-infos
  → No issues found!
flutter test
  → 00:04 +42: All tests passed!
flutter build appbundle --release
  → Built build\app\outputs\bundle\release\app-release.aab (57.4MB)
flutter build apk --release
  → Built build\app\outputs\flutter-apk\app-release.apk (57.5MB)
```

Bukti layar: [`../screenshots/03-kandidat-beta-terminal.png`](../screenshots/03-kandidat-beta-terminal.png)

## 3. Distribusi

### 3.1 Yang tidak tersedia

| Layanan | Status | Alasan |
|---|---|---|
| Google Play Console — Internal testing | Tidak tersedia | Belum memiliki akun Play Console (butuh registrasi berbayar) |
| Firebase App Distribution | Tidak tersedia | Belum memiliki proyek Firebase (`flutterfire configure` butuh akun Google yang belum saya pakai untuk ini) |
| Perangkat Android fisik / emulator | Tidak tersedia | Tidak ada perangkat terhubung ke `adb devices` dan tidak ada AVD di mesin ini |

Karena itu **tidak ada unggahan AAB ke track pengujian mana pun yang
benar-benar dilakukan**, dan tidak ada tautan opt-in tester yang bisa saya
bagikan. Saya tidak membuat bukti distribusi yang tidak nyata.

### 3.2 Demonstrasi alternatif yang benar-benar dilakukan

1. **Artefak rilis lengkap dan dapat dipasang.** AAB dan APK release
   berhasil dibangun dari commit kandidat (lihat tabel di atas). APK inilah
   yang menjadi jalur distribusi privat sementara: cukup dikirim ke tester
   melalui kanal pribadi lalu dipasang manual (*sideload*), dengan
   pengaturan "install from unknown sources" di perangkat tester.
2. **Aplikasi dijalankan dan fitur rilis diverifikasi** di Chrome
   (390×844): halaman Pengaturan menampilkan versi `1.0.0+3`, status
   monitoring, dan tombol umpan balik beta — ketiganya terlihat pada
   screenshot di README minggu ini.
3. **Event `beta_feedback_sent` dipicu sungguhan** melalui tombol
   tersebut; karena Firebase belum terkonfigurasi, event tercatat di log
   lokal aplikasi (lihat bagian 4).

### 3.3 Bukti instalasi yang bisa diberikan nanti

Saat perangkat uji tersedia, bukti instalasi yang diminta jobsheet
direkam per laporan: versi/build, jenis perangkat dan OS, langkah
reproduksi, hasil harian vs aktual, dan tangkapan layar yang sudah
disamarkan. Formatnya sudah saya siapkan di bagian 6.

## 4. Crashlytics dan Analytics

### 4.1 Kode yang sudah dipasang

- `lib/core/monitoring.dart` — kelas `Monitoring`:
  - `init()` memanggil `Firebase.initializeApp()` lalu memasang handler
    persis seperti jobsheet:
    - `FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError`
    - `PlatformDispatcher.instance.onError` → `recordError(..., fatal: true)`
  - `logBetaFeedbackSent()` memanggil
    `FirebaseAnalytics.instance.logEvent(name: 'beta_feedback_sent',
    parameters: {'screen_name': 'settings'})`.
- `lib/main.dart` — `await Monitoring.init()` dijalankan paling awal.
- `lib/pages/settings_page.dart` — tiga penambahan:
  - **Versi rilis beta** (via `package_info_plus`) → menampilkan `1.0.0+3`,
    bukti visual build number yang benar.
  - **Status monitoring** → menampilkan kondisi koneksi Firebase.
  - **Tombol "Kirim umpan balik beta"** → memicu event `beta_feedback_sent`.

### 4.2 Arti event (didokumentasikan sesuai jobsheet)

| Event | Parameter | Arti |
|---|---|---|
| `beta_feedback_sent` | `screen_name=settings` | Pengguna menekan tombol umpan balik beta di halaman Pengaturan. Tanpa isi formulir, email, token, maupun identitas pengguna. |

### 4.3 Keterbatasan (jujur)

- `flutterfire configure` **belum dijalankan** — belum ada proyek
  Firebase, sehingga tidak ada `firebase_options.dart` dan tidak ada
  dashboard Crashlytics/Analytics untuk diverifikasi. Pesan error yang
  menuntut itu saya jadikan kondisi normal di kode: `Monitoring.init()`
  menangkap kegagalan konfigurasi, memasang handler yang tetap mencatat
  ke **log lokal**, dan menampilkan statusnya di Pengaturan.
- Konsekuensinya, saat ini crash/telemetri tercatat lokal saja
  (`Monitoring.localLog`, maksimum 50 entri, hanya berisi `jenis: tipe`
  tanpa stack trace mentah maupun data pribadi). Begitu akun Firebase
  tersedia, langkahnya: `flutter pub add firebase_crashlytics
  firebase_analytics` (sudah terpasang) → `flutterfire configure` →
  build ulang → verifikasi dashboard.
- Tidak ada error uji yang dikirim ke layanan monitoring mana pun,
  karena layanannya memang belum terhubung.

## 5. Temuan, dampak, dan keputusan

| Temuan | Dampak | Keputusan |
|---|---|---|
| Tanpa proyek Firebase, `Firebase.initializeApp()` melempar error di awal `main()` | Aplikasi bisa gagal start bila dibiarkan | Ditangkap di `Monitoring.init()`; handler error tetap terpasang dengan pencatatan lokal — aplikasi selalu jalan |
| `firebase_core`/`firebase_crashlytics` tidak memaksa plugin google-services di level library | Build tetap bisa jalan tanpa `google-services.json` | Paket dipertahankan; build APK+AAB terbukti hijau dengan paket terpasang |
| Tidak ada perangkat/AVD untuk uji instalasi | Bukti instalasi tidak bisa direkam minggu ini | Didokumentasikan sebagai keterbatasan; APK sideload disiapkan sebagai jalur distribusi privat |
| Log PowerShell penuh warning Java native-access | Sulit dibaca di bukti layar | Noise dibersihkan saat menyusun bukti; isi perintah dan hasil tidak diubah |
| Run #7 CI gagal di `:firebase_core:lintVitalAnalyzeRelease` pada JDK 17 | Build APK/AAB CI merah walau kode lulus | Workflow memakai Temurin 21; terbukti lokal build APK + AAB lulus |

**Keputusan rilis: TAHAN perluasan distribusi.** Kandidat `1.0.0+3`
dinyatakan *siap secara teknis* (pemeriksaan lulus, AAB/APK jadi, kode
monitoring terpasang), tetapi **belum layak diperluas** karena dua hal:
telemetri belum terhubung ke layanan (crash tester tidak akan terlihat
oleh saya) dan belum ada bukti instalasi di perangkat nyata. Melanjutkan
distribusi tanpa keduanya berarti merilis tanpa bisa memantau — persis
yang dicegah jobsheet.

## 6. Template bukti laporan tester (untuk dipakai nanti)

```text
Versi/build      : 1.0.0+3 (commit af3ecd9)
Perangkat/OS     : [model], Android [versi]
Langkah          : [langkah reproduksi]
Hasil harian     : [yang diharapkan]
Hasil aktual     : [yang terjadi]
Bukti            : [screenshot yang sudah disamarkan — tanpa kredensial]
```

## 7. Catatan penggunaan AI

- **Konteks log yang disamarkan:** ketika menganalisis kegagalan build
  (error Kotlin incremental, pesan pemeriksaan versi Flutter), saya hanya
  menyertakan pesan error, nama task, dan versi dependensi. Path absolut
  berisi nama pengguna, token, email, dan URL privat tidak pernah saya
  masukkan ke prompt.
- **Saran AI yang saya verifikasi sendiri:** saran membuka sumber
  `DependencyVersionChecker.kt` untuk mencari ambang versi saya cek
  langsung ke file tersebut di repo Flutter; angka ambangnya saya cocokkan
  dengan perilaku build nyata. Saran menambah
  `kotlin.incremental=false` saya uji dengan build APK + AAB lokal
  sebelum diterima.
- **Cara verifikasi umum:** setiap saran diperlakukan sebagai hipotesis
  — diverifikasi lewat `flutter analyze`, `flutter test`, build nyata,
  atau membaca dokumentasi resmi sebelum masuk ke repository.
- Pekerjaan dokumentasi laporan ini ditulis berdasarkan catatan proses
  dan hasil pemeriksaan yang benar-benar dijalankan.

## 8. Refleksi

**Bukti apa yang diperlukan sebelum memperluas distribusi beta?**
Minimal tiga: (1) hasil pemeriksaan lulus pada commit kandidat — format,
analyze, test; (2) telemetri yang benar-benar terhubung, artinya
Crashlytics menerima satu error uji dan Analytics mencatat event
terencana dengan versi yang benar, sehingga crash tester bisa saya lihat;
(3) bukti instalasi dan pengujian alur utama di minimal satu perangkat
nyata. Tanpa nomor 2, saya merilis buta; tanpa nomor 3, saya tidak tahu
apakah AAB-nya terpasang.

**Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?**
Saya membandingkan kesiapan teknis terhadap kemampuan memantau. Kandidat
ini lolos semua pemeriksaan dan artefaknya jadi, tapi dua syarat
pengawasan tidak terpenuhi: belum ada koneksi ke layanan monitoring dan
belum ada bukti instalasi. Karena itu statusnya *siap tapi ditahan* —
dilanjutkan setelah `flutterfire configure` bisa dijalankan dan satu
perangkat uji tersedia. Kalau nanti muncul issue yang memengaruhi alur
utama dengan jumlah pengguna terdampak signifikan, keputusannya adalah
menahan perluasan track dan mengikuti prosedur rollback, mencatat
alasan, bukti, penanggung jawab, dan versi perbaikannya.

**Data apa yang tidak perlu dikirim ke layanan monitoring?**
Kredensial dan token (API key AI, keystore, password), email serta
identitas pribadi tester, isi formulir/isi catatan pengguna, URL privat
atau payload data pengguna, dan stack trace mentah yang memuat path
bernama pengguna. Di kode saya batasi `Monitoring.localLog` hanya berisi
`jenis: tipe-error` tanpa pesan mentah, dan parameter event hanya
`screen_name` — bukan isi aksi pengguna.
