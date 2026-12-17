# Portofolio Praktikum Pemrograman Mobile

Repo ini tempat saya mengumpulkan tugas mingguan mata kuliah Pemrograman
Mobile — Jurusan Teknologi Informasi, Politeknik Negeri Malang. Semua
dikerjakan pakai Flutter SDK dan bahasa Dart. Tiap folder minggu isinya
lengkap: kode, test, screenshot bukti, dan catatan pengerjaan saya.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev/) [![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev/) [![Progress](https://img.shields.io/badge/progress-minggu_15-blue)](portfolio-summary.md)

## Profil

- **Nama:** M.Adhitya Yusuf Al-Ayyubi
- **NIM:** 244107020045 — **Kelas:** TI-2H
- **Prodi:** Teknik Informatika, **Jurusan:** Teknologi Informasi
- **Kampus:** Politeknik Negeri Malang

## Peta pengerjaan

| # | Materi | Kondisi | Bukti |
| --- | --- | --- | --- |
| 01 | Ekosistem Mobile & Flutter Refresh | Selesai | [`01-...`](01-week-1-mobile-development-ecosystem-flutter-refresh) |
| 02 | Declarative UI & Responsive Design | Selesai | [`02-...`](02-week-2-declarative-ui-responsive-design) |
| 03 | Navigation & State Management (Riverpod) | Selesai | [`03-...`](03-week-3-navigation-state-management) |
| 04 | Networking & REST API | Selesai | [`04-...`](04-week-4-networking-rest-api) |
| 05 | Local Storage & Offline-First | Selesai | [`05-...`](05-week-5-local-storage-offline-first) |
| 06 | Authentication, Security & FCM | Selesai | [`06-...`](06-week-6-authentication-security-fcm) |
| 07 | Clean Architecture | Selesai | [`07-...`](07-week-7-clean-architecture) |
| 08 | Mid Project Review & Code Review | Selesai | [`08-...`](08-week-8-mid-project-review) |
| 09 | AI-assisted Development / Vibe Coding | Selesai | [`09-...`](09-week-9-ai-assisted-development) |
| 10 | AI Feature Integration | Selesai | [`10-...`](10-week-10-ai-feature-integration) |
| 11 | Performance Optimization | Selesai | [`11-...`](11-week-11-performance-optimization) |
| 12 | Testing & Quality Assurance | Selesai | [`12-...`](12-week-12-testing-quality-assurance) |
| 13 | CI/CD & Automation | Selesai | [`13-...`](13-week-13-ci-cd-automation) |
| 14 | Deployment & Monitoring | Selesai | [`14-...`](14-week-14-deployment-monitoring) |
| 15 | Secure Mobile Development | Selesai | [`15-...`](15-week-15-secure-mobile-development) |
| 16 | Final Project Expo | Belum mulai | [`16-...`](16-week-16-final-project-expo) |

## Cerita tiap minggu

### Minggu 1 — Ekosistem & refresh Flutter

Awalnya cuma siapin environment (`flutter doctor`/`devices`), latihan dasar
Dart, terus bikin aplikasi profil mahasiswa pertama. Saya juga nulis catatan
bedanya hot reload sama hot restart.
Selengkapnya: [`01-.../README.md`](01-week-1-mobile-development-ecosystem-flutter-refresh/README.md)

### Minggu 2 — UI deklaratif & responsif

Bikin dashboard Academic Overview: header profil + 4 kartu (Assignments,
Attendance, GPA, Current Week). Di HP 390px jadi satu kolom, di layar 1100px
jadi dua kolom pakai `LayoutBuilder`. Ganti tema pakai `CupertinoSwitch`
plus label `Semantics`. 4 widget test lolos.
Selengkapnya: [`02-.../README.md`](02-week-2-declarative-ui-responsive-design/README.md)

### Minggu 3 — Navigasi & state

Belajar GoRouter (`/`, `/produk`, `/stats`, detail berparameter) dan state
pakai Riverpod (`Notifier` + filter Semua/Aktif/Selesai). `AsyncValue` buat
nanganin loading, error + tombol Coba lagi, success, sampai empty. 6 test
lolos, analyze bersih.
Selengkapnya: [`03-.../README.md`](03-week-3-navigation-state-management/README.md)

### Minggu 4 — Networking & REST API

HTTP client terpusat pakai `dio` (base URL, timeout 10 detik, interceptor),
model `Post`/`Comment` yang aman dari null, pola repository, 4 state UI,
infinite scroll 10 item per halaman, dan detail `/post/:id` + komentar.
10 test lolos, analyze bersih.
Selengkapnya: [`04-.../README.md`](04-week-4-networking-rest-api/README.md)

### Minggu 5 — Penyimpanan lokal & offline-first

Tema + terakhir dibuka saya simpan di `SharedPreferences`; catatan di SQLite.
Ada dirty flag + tombol Sync, cache-first buat `GET /posts`, dan toggle
`forceOffline` biar bukti mode pesawatnya jelas. Detail `/note/:id`.
7 test lolos, analyze bersih.
Selengkapnya: [`05-.../README.md`](05-week-5-local-storage-offline-first/README.md)

### Minggu 6 — Auth, keamanan & FCM

Login mock + guard route, token di secure storage, Dio yang refresh otomatis
sekali kalau kena 401, terus FCM (permission, token lifecycle, topik,
handler 3 state + deep link `/pengumuman/:id`). 13 test lolos.
Selengkapnya: [`06-.../README.md`](06-week-6-authentication-security-fcm/README.md)

### Minggu 7 — Clean Architecture

Refactor fitur `notes` dari Week 5 jadi feature-first: `domain` (entity,
interface repository, 3 use case) di dalam, `data` (model + impl SQLite)
yang mewujudkan, `presentation` (wiring DI + halaman). Error diseragamkan
jadi `Failure`. Saya nolak use case buat tiap CRUD biar nggak
over-engineering. 3 grep sterilitas nol hasil, UI sama persis, 16 test lolos.
Selengkapnya: [`07-.../README.md`](07-week-7-clean-architecture/README.md)

### Minggu 8 — Mid review & code review

Belajar GitFlow (`develop` + `fix/*`), bikin issue + PR kecil (28 tambah /
1 hapus), review 5 temuan (2 saya terima, 2 saya tolak pakai bukti), tiga
mesin hijau (format/analyze/test, 17 lulus), plus CI portofolio.
Selengkapnya: [`08-.../README.md`](08-week-8-mid-project-review/README.md)

### Minggu 9 — AI-assisted development

Tambah fitur pencarian catatan (judul/isi + empty state) lewat workflow
AI-assisted (generate → verify → test → refactor → explain). Filter dipindah
dari widget ke domain use case `SearchNotes` (murni Dart, grep steril 0).
Bukti test merah: query `BELANJA` gagal di draf awal (case-sensitive),
lalu lulus setelah normalisasi di domain. 25 test lulus, analyze bersih.
Selengkapnya: [`09-.../README.md`](09-week-9-ai-assisted-development/README.md)

### Minggu 10 — Integrasi fitur AI

Integrasi chat AI (Google Gemini) ke project notes. API key di
`flutter_secure_storage` (bukan di kode), Dio + `gemini-1.5-flash`,
error handling per tipe (timeout/koneksi/HTTP), fallback coba lagi,
dan halaman obrolan di `lib/features/ai/`. 32 test lulus, analyze bersih.
Selengkapnya: [`10-.../README.md`](10-week-10-ai-feature-integration/README.md)

### Minggu 11 — Optimasi performa

Optimasi project Week 10: halaman daftar dipecah jadi Consumer scoped
(banner offline, pencarian, sync bar, daftar) supaya toggle kecil tidak
me-rebuild seluruh daftar — test rebuild-nya merah di kode lama lalu
hijau. Ditambah `select` Riverpod, `RepaintBoundary`, dispose controller
dialog, dan harness FrameTiming before/after (angka frame tidak berubah
signifikan, yang dibuang adalah rebuild-nya). 39 test lulus, analyze bersih.
Selengkapnya: [`11-.../README.md`](11-week-11-performance-optimization/README.md)

### Minggu 12 — Testing & Quality Assurance

Lanjut dari Week 11 (`week11_perf` → `week12_testing`): menambahkan tiga
skenario alur utama (tambah catatan, cari catatan, buka detail) yang diuji
lewat `_StoringFakeRepo` di memori. Integration test penuh ditulis di
`integration_test/app_test.dart` tapi belum bisa dijalankan karena VS Build
Tools tidak terinstal dan web belum didukung runner Flutter 3.47 — kendala
yang sama sejak Week 1. 42 test lulus, coverage 49,2%, analyze bersih.
Selengkapnya: [`12-.../README.md`](12-week-12-testing-quality-assurance/README.md)

### Minggu 13 — CI/CD & Automation

Menambahkan pipeline GitHub Actions (`.github/workflows/flutter-ci.yml`) yang
memeriksa format, analisis statis, dan test otomatis saat push atau pull
request ke `main`, lalu build APK dan AAB sebagai artefak yang dapat
diunduh dari tab Actions. Versi aplikasi dinaikkan jadi `1.0.0+2`. Dua
kegagalan run pertama CI saya perbaiki sungguhan, bukan dengan menghapus
pemeriksaan: 16 pesan deprecation `package:flutter/material.dart` di
Flutter 3.50 (lokal masih 3.47.2) saya migrasi ke paket resmi
`material_ui`, lalu AGP/Gradle/Kotlin project saya naikkan ke nilai
template Flutter 3.50 (9.3.1 / 9.5.0 / 2.4.20). Build APK + AAB kini
bisa diverifikasi juga di lokal, dan run #5 di GitHub Actions sukses
menghasilkan artefak `android-builds` (81,3 MB). Selengkapnya:
[`13-.../README.md`](13-week-13-ci-cd-automation/README.md)

### Minggu 14 — Deployment & Monitoring

Kandidat rilis beta `1.0.0+3` (commit `af3ecd9`) dengan AAB 57,4 MB dan
APK 57,5 MB; pemeriksaan lulus semua. Saya pasang lapisan monitoring
(`Monitoring.init()` + Crashlytics/Analytics + event `beta_feedback_sent`)
dan tombol umpan balik + versi rilis di Pengaturan. Play Console, proyek
Firebase, dan perangkat uji tidak tersedia, jadi unggahan ke track
pengujian tidak saya lakukan dan keterbatasannya saya dokumentasikan
jujur di `docs/release-report.md` — termasuk keputusan menahan
distribusi karena telemetri belum terhubung. Selengkapnya:
[`14-.../README.md`](14-week-14-deployment-monitoring/README.md)

### Minggu 15 — Secure Mobile Development

Saya menghardening aplikasi yang sama (`week12_testing`) dan menaikkan versi
jadi `1.0.1+4`. Tujuh temuan diperbaiki: API key tidak lagi di-prefill atau
ditampilkan di Pengaturan (field disamarkan dan dikosongkan setelah simpan),
key dikirim lewat header `x-goog-api-key` bukan `?key=`, error mentah
diredaksi, akses secure storage dipusatkan di `ApiKeyStore`, logging hanya
debug dan tanpa header/body/error, manifest dikeraskan (`allowBackup=false`,
cleartext ditolak, `AD_ID` dibuang), serta build release di-obfuscate dengan
debug symbols terpisah. Saya juga menulis threat model, security review
(OWASP Mobile Top 10 2024 + privasi + transparansi AI), dan risk register
berisi risiko residual yang diterima secara eksplisit. Hasil lokal: format 0
berubah, analyze bersih, **53 test lulus** (42 lama + 11 test keamanan), APK
53,2 MB, AAB 54,1 MB. Karena tidak ada perangkat/emulator Android, bukti
runtime Android tidak saya klaim; workflow CI sudah diperbarui dan run-nya
menunggu push berikutnya. Selengkapnya:
[`15-.../README.md`](15-week-15-secure-mobile-development/README.md)

## Cara jalanin salah satu project

```bash
flutter doctor
cd 02-week-2-declarative-ui-responsive-design
flutter pub get
flutter run -d chrome
```

## Sumber yang saya pakai

- Codelab praktikum JTI Polinema (<https://jti-polinema.github.io/flutter-codelab/>)
- Dokumentasi Flutter (<https://docs.flutter.dev/>) · Panduan Dart (<https://dart.dev/guides>) · Riverpod (<https://riverpod.dev/docs>)
