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
| Setup Java | `actions/setup-java@v6` (Temurin 17) | JDK untuk build APK/AAB |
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

## Kendala yang tidak bisa diuji lokal

Di mesin saya (Windows) build APK/AAB **tidak bisa dijalankan lokal** karena:
- Android SDK lisensi belum disetujui (`flutter doctor --android-licenses`
  membutuhkan interaksi `y/n` yang tidak bisa dijalankan non-interaktif),
- Visual Studio Build Tools instalasi tidak lengkap.

Build APK dan AAB dilakukan oleh GitHub Actions di runner
`ubuntu-latest`, tempat `subosito/flutter-action` menangani lisensi Android
SDK secara otomatis. Bukti hasil (tab Actions + artefak yang dapat diunduh)
akan tersedia setelah file workflow ini di-push ke GitHub.

## Pemeriksaan yang dijalankan (lokal, sudah diverifikasi)

Sebelum commit, saya menjalankan yang sama di project Week 12:

```bash
cd 12-week-12-testing-quality-assurance/week12_testing
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test --coverage
```

Hasil:
- Format: lulus (tidak ada perubahan yang perlu dirapikan)
- Analyze: `No issues found!`
- Test: `42 test lulus`, coverage `49,2%`

Detail test Week 12: [`12-week-12-testing-quality-assurance/README.md`](../12-week-12-testing-quality-assurance/README.md)

## Refleksi

**Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?**
Workflow mencegah kode yang tidak diformat, analisis yang bermasalah, atau
test yang gagal masuk ke `main`. Misalnya bila seseorang menambah widget
tetapi lupa jalankan `flutter analyze`, job akan gagal pada PR dan perubahan
tidak bisa di-merge sebelum diperbaiki.

**Informasi apa yang dibutuhkan untuk menyelidiki build yang gagal?**
Log setiap step di tab Actions (GitHub): mana step yang gagal, pesan error
dari `flutter analyze` atau `flutter test`, serta artefak build bila gagal
pada tahap `flutter build apk` / `appbundle`.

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
