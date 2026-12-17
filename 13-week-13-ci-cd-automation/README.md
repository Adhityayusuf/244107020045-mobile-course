# Minggu 13 — CI/CD Automation

Saya menambahkan pipeline CI/CD menggunakan GitHub Actions agar pemeriksaan
kode (format, analisis, test) dan build aplikasi (APK + AAB) berjalan
secara otomatis dan konsisten setiap kali ada perubahan di branch `main`
atau pull request.

**M.Adhitya Yusuf Al-Ayyubi · NIM 244107020045 · TI-2H**

## Peta folder

```text
13-week-13-ci-cd-automation/
├── README.md
└── screenshots/
    └── ci-run-5-sukses.png
```

Workflow CI berada di root repo:

```text
.github/workflows/flutter-ci.yml
```

Project yang diperiksa workflow adalah project terakhir
(`12-week-12-testing-quality-assurance/week12_testing`). Sejak Week 13
folder project ini ikut ter-track di Git — sebelumnya di-ignore dan hanya
`lib/`/`test/` di level minggu yang masuk repo — karena workflow
menjalankannya langsung dari hasil checkout. Artefak build seperti
`.dart_tool/`, `build/`, dan `coverage/` tetap diabaikan oleh
`.gitignore` bawaan Flutter di dalam project.

## Workflow CI — `.github/workflows/flutter-ci.yml`

**Pemicu (event):**
- `push` ke branch `main`
- `pull_request` ke branch `main`
- `workflow_dispatch` (jalankan manual dari tab Actions)

**Job:** `test-and-build` di `ubuntu-latest`.

| Langkah | Perintah | Tujuan |
|---|---|---|
| Checkout | `actions/checkout@v7` | Ambil source code |
| Setup Flutter | `subosito/flutter-action@v2` (channel stable) | Pasang Flutter SDK |
| Setup Java | `actions/setup-java@v6` (Temurin 21; awalnya 17, dinaikkan di minggu 14 karena bug lint AGP 9.3) | JDK untuk build APK/AAB |
| Pub get | `flutter pub get` | Unduh dependensi |
| Format | `dart format --output=none --set-exit-if-changed lib test` | Kode harus rapi |
| Analisis | `flutter analyze --fatal-infos` | Analisis statis; info fatal gagalkan job |
| Test | `flutter test --coverage` | Unit + widget test, hasilkan coverage |
| Build APK | `flutter build apk --release` | Artefak untuk instalasi / uji internal |
| Build AAB | `flutter build appbundle --release` | Artefak distribusi Google Play |
| Upload artefak | `actions/upload-artifact@v7` | Simpan APK + AAB, unduh dari tab Actions |

Artefak yang disimpan (`android-builds`, retention 7 hari):
- `build/app/outputs/flutter-apk/app-release.apk`
- `build/app/outputs/bundle/release/app-release.aab`

**Izin minimum:** `permissions: contents: read` (job hanya
membaca kode, tidak perlu izin tulis). Concurrency group mencegah run
berturut-turut menumpuk pada branch yang sama — kalau ada push baru saat
run sebelumnya masih berjalan, run lama otomatis dibatalkan (pesan
"Canceling since a higher priority waiting request exists" itu tanda
fitur ini bekerja, bukan kegagalan kode). Cukup tunggu run terakhir
selesai untuk melihat hasilnya.

## Versi aplikasi

`pubspec.yaml` Week 12 (`week12_testing`) sebelumnya `1.0.0+1`, saya naikkan
build number jadi **`1.0.0+2`** (semantic versioning: build number naik
untuk setiap unggahan baru; versi aplikasi tetap `1.0.0` karena tidak ada
perubahan API yang breaking). Tag rilis nanti bisa diformat `v1.0.0`.

## Kendala build lokal (dan bagaimana akhirnya selesai)

Selama beberapa minggu saya catat build APK/AAB tidak bisa dijalankan di
mesin lokal karena Android SDK lisensi belum disetujui dan Visual Studio
Build Tools tidak lengkap. Ketika saya coba ulang di minggu ini, ternyata
lisensi itu **tidak** menghalangi build Android — build justru berhenti di
error Kotlin:

```text
Execution failed for task ':shared_preferences_android:compileReleaseKotlin'.
> Could not close incremental caches ...: class-fq-name-to-source.tab, ...
```

Penyebabnya bug lama di Windows (JetBrains KT-63983, flutter/flutter#105395):
project saya berada di drive `E:` sedangkan Pub cache di drive `C:`, dan
Kotlin incremental compiler gagal membuat path relatif antar-drive. KGP
≥2.3.20 membuat error ini mematikan build. Saya perbaiki dengan
`kotlin.incremental=false` di `android/gradle.properties` (kompilasi plugin
jadi non-incremental; di CI pengaruhnya nol karena checkout selalu bersih).

Hasilnya sekarang build APK dan AAB **berhasil penuh di lokal**:

```text
√ Built build\app\outputs\flutter-apk\app-release.apk (56.3MB)
√ Built build\app\outputs\bundle\release\app-release.aab (55.4MB)
```

Masalah lokal yang tersisa hanya Visual Studio Build Tools — itu untuk build
Windows desktop, tidak memengaruhi build Android.

## Pemeriksaan yang dijalankan (lokal, sudah diverifikasi)

Sebelum commit, saya menjalankan yang sama di project Week 12:

```bash
cd 12-week-12-testing-quality-assurance/week12_testing
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release
flutter build appbundle --release
```

Hasil:
- Format: lulus (tidak ada perubahan yang perlu dirapikan)
- Analyze: `No issues found!`
- Test: `42 test lulus`, coverage `49,2%`
- Build APK: sukses — `app-release.apk` 56,3 MB
- Build AAB: sukses — `app-release.aab` 55,4 MB

Detail test Week 12: [`12-week-12-testing-quality-assurance/README.md`](../12-week-12-testing-quality-assurance/README.md)

## Masalah pertama yang ditemukan CI

Run pertama di GitHub Actions **gagal di step `flutter analyze --fatal-infos`**
dengan 16 pesan info yang sama:

```text
info • 'package:flutter/material.dart' is deprecated and shouldn't be used.
      Use package:material_ui/material_ui.dart instead.
      This feature was deprecated after v3.47.0.0.pre.
```

Penyebabnya: workflow memakai `channel: stable` (Flutter 3.50, rilis 11
November 2026) yang secara resmi mendeprecasi `package:flutter/material.dart`,
sedangkan Flutter di mesin lokal saya masih 3.47.2 sehingga analyze lokal
tidak menampilkan peringatan itu. Jadi CI justru lebih ketat dari mesin
saya — dan itu gunanya pemeriksaan dijalankan di lingkungan yang konsisten.

Perbaikan yang saya lakukan (bukan menghapus pemeriksaan `--fatal-infos`):

```bash
flutter pub add material_ui          # paket resmi Flutter pengganti material.dart
dart fix --apply --code=migrate_design_widgets
```

Hasilnya 16 file berubah — hanya baris import yang diganti dari
`package:flutter/material.dart` ke `package:material_ui/material_ui.dart`.
Setelah itu saya jalankan ulang format, analyze, dan test di lokal: semuanya
lulus (42 test hijau). `pubspec.lock` ikut di-commit supaya CI memakai
versi dependensi yang sama dengan yang sudah saya uji.

## Masalah kedua yang ditemukan CI

Setelah analyze dan test lulus, run berikutnya **gagal di step
`flutter build apk --release`**:

```text
Error: Your project's Android Gradle Plugin version (9.1.0) is lower than
Flutter's minimum supported version of Android Gradle Plugin version 9.1.1.
Warning: Flutter support for your project's Gradle version (9.3.1) will soon
be dropped. Please upgrade ... to a version of at least 9.5.0 soon.
```

Error AGP memang yang menghentikan build, tetapi dari pesan di log saya
tahu masih ada pemeriksaan versi lain yang menunggu. Saya buka sumber
Flutter stable (`DependencyVersionChecker.kt`) dan ketemu ambang pastinya:

| Dependensi | Gagal bila < | Warning bila < | Versi lama kita |
|---|---|---|---|
| Gradle | 9.3.1 | 9.5.0 | 9.3.1 (warning) |
| AGP | 9.1.1 | 9.3.1 | 9.1.0 (**gagal**) |
| Kotlin KGP | 2.4.10 | 2.4.20 | 2.4.0 (akan **gagal** di run berikutnya) |

Kalau saya hanya menaikkan AGP, run berikutnya pasti jatuh di pemeriksaan
Kotlin. Jadi saya samakan ketiganya dengan nilai template Flutter 3.50
(`templateAndroidGradlePluginVersion`, `templateDefaultGradleVersion`,
`templateKotlinGradlePluginVersion`):

| File | Sebelum | Sesudah |
|---|---|---|
| `android/settings.gradle.kts` — AGP | 9.1.0 | 9.3.1 |
| `android/settings.gradle.kts` — Kotlin | 2.4.0 | 2.4.20 |
| `android/gradle/wrapper/gradle-wrapper.properties` | 9.3.1 | 9.5.0 |

Saya sengaja **tidak** memakai flag bypass
`--android-skip-build-dependency-validation` yang ditawarkan pesan error —
melewati pemeriksaan sama saja dengan membuat workflow terlihat hijau
tanpa perbaikan sebenarnya.

Setelah perubahan ini, `gradlew help` lulus dan build APK + AAB berdua
berhasil di lokal (lihat bagian kendala build di atas), jadi ketiga langkah
build di workflow sudah teruji sebelum di-push.

## Bukti hasil: run #5 sukses

Setelah commit `f4b4395` di-push ke `main`, workflow berjalan penuh tanpa
ada step yang gagal:

- Status: **Success**, total durasi **5m 25s**, dipicu oleh push
- Semua step lulus berurutan: checkout → setup Flutter → setup Java →
  pub get → format → analyze → test (42 test) → build APK → build AAB →
  upload artefak
- Artefak **`android-builds` (81,3 MB)** tersedia untuk diunduh dari
  halaman run, berisi `app-release.apk` dan `app-release.aab`

![Run #5 workflow Flutter CI di GitHub Actions: status Success, durasi 5m 25s, job test-and-build lulus, artefak android-builds 81,3 MB](screenshots/ci-run-5-sukses.png)

## Refleksi

**Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?**
Contoh nyatanya dari run pertama workflow ini: analyze di CI menangkap 16
pesan deprecation `package:flutter/material.dart` yang tidak muncul di
Flutter versi lokal saya (3.47.2) karena deprecation itu baru berlaku di
Flutter 3.50. Selain itu, workflow mencegah kode yang tidak diformat, test
yang gagal, atau build yang rusak masuk ke `main` — misalnya bila seseorang
menambah widget tetapi lupa jalankan `flutter analyze`, job akan gagal pada
PR dan perubahan tidak bisa di-merge sebelum diperbaiki.

**Informasi apa yang dibutuhkan untuk menyelidiki build yang gagal?**
Log setiap step di tab Actions (GitHub): mana step yang gagal, pesan error
dari `flutter analyze` atau `flutter test`, serta artefak build bila gagal
pada tahap `flutter build apk` / `appbundle`. Saat menyelidiki kegagalan
pertama tadi, saya juga perlu tahu versi Flutter yang dipakai CI (channel
stable = 3.50) untuk membandingkannya dengan versi lokal (3.47.2) —
perbedaan versi toolchain itulah sumber 16 pesan deprecation-nya.

**Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?**
- Signing APK/AAB (keystore produksi tidak boleh disimpan di repo;
  gunakan GitHub Secrets untuk material sensitif).
- Konfigurasi aplikasi, izin, dan pengujian pada perangkat nyata.
- Upload ke Google Play Store — workflow ini belum melakukannya.
- Review manusia pada pull request sebelum merge ke `main`.

## Menjalankan workflow

1. Push file `.github/workflows/flutter-ci.yml` ke branch `main`.
2. Buka tab **Actions** di repository GitHub.
3. Pilih run "Flutter CI", tinjau tiap step.
4. Jika lulus, unduh artefak `android-builds` (APK + AAB) dari halaman run.
