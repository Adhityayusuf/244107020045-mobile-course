# Minggu 15 - Secure Mobile Development

Minggu ini saya tidak membuat aplikasi baru. Saya meninjau dan mengeraskan
aplikasi yang sudah saya pakai sejak Week 12 (`week12_testing`), lalu
membuktikan perbaikannya dengan test, scan statis, manifest release, build
nyata, dan screenshot. Versi aplikasi naik dari `1.0.0+3` menjadi **`1.0.1+4`**.

**M.Adhitya Yusuf Al-Ayyubi - NIM 244107020045 - TI-2H**

## Peta folder

```text
15-week-15-secure-mobile-development/
├── README.md
├── docs/
│   ├── threat-model.md          # aset, aktor, aliran data, 13 ancaman + kontrol
│   ├── security-review.md       # OWASP Mobile Top 10 2024, temuan SEC-001..007, privasi, AI
│   └── risk-register.md         # risiko residual yang diterima + pemicu tinjauan
└── screenshots/
    ├── 01-pengaturan-api-key-tersimpan.png
    ├── 02-input-api-key-tersamar.png
    ├── 03-verifikasi-test-terminal.png
    └── 04-hardening-build-terminal.png
```

Perubahan kode dan konfigurasi ada di project yang sama dengan minggu
sebelumnya:

```text
12-week-12-testing-quality-assurance/week12_testing/
├── lib/
│   ├── core/security/api_key_store.dart              # baru: ApiKeyStore + SecureApiKeyStore
│   ├── data/api_client.dart                          # LogInterceptor hanya debug, tanpa header/body/error
│   ├── core/monitoring.dart                          # debugPrint hanya kDebugMode + redaksi
│   ├── pages/settings_page.dart                      # API key disamarkan, tidak di-prefill
│   ├── features/ai/...                               # key via header, error generik, pakai ApiKeyStore
│   └── features/performance/...                      # debugPrint benchmark hanya debug
├── android/app/src/main/
│   ├── AndroidManifest.xml                           # allowBackup=false, cleartext=false, AD_ID dibuang
│   └── res/xml/network_security_config.xml           # baru: HTTPS + CA sistem saja
├── test/security_test.dart                           # baru: 11 test keamanan
└── pubspec.yaml                                      # versi 1.0.1+4
```

Workflow CI di root (`.github/workflows/flutter-ci.yml`) juga saya perbarui
agar build APK/AAB memakai `--obfuscate --split-debug-info=build/symbols` dan
mengunggah `build/symbols/` sebagai artefak.

## Apa yang saya kerjakan

Saya mulai dari threat model: daftar aset (API key, catatan SQLite,
pertanyaan chat AI, preferensi, log, artefak rilis, manifest/izin, kode/CI),
aktor ancaman, dan batas kepercayaan. Dari situ saya memetakan OWASP Mobile
Top 10 (2024), meninjau kode, lalu memilih perbaikan kecil yang berdampak
nyata tanpa merusak 42 test lama. Semua detail ada di tiga dokumen:

- [`docs/threat-model.md`](docs/threat-model.md)
- [`docs/security-review.md`](docs/security-review.md)
- [`docs/risk-register.md`](docs/risk-register.md)

### Tujuh temuan yang diperbaiki

| ID | Temuan sebelum hardening | Perbaikan | Bukti |
|---|---|---|---|
| SEC-001 | Halaman Pengaturan mengisi field dengan API key tersimpan dan menampilkannya tanpa disamarkan | Field selalu kosong, `obscureText: true`, saran/autocorrect mati, status hanya "tersimpan (disamarkan)", nilai tidak pernah ditampilkan ulang, tombol Hapus | Test SEC-001; screenshot 01 & 02 |
| SEC-002 | API key dikirim di URL `...generateContent?key=$apiKey` | Key dikirim lewat header `x-goog-api-key`; URL tanpa query key | Test SEC-002 |
| SEC-003 | Catch-all menampilkan `Terjadi kesalahan: $e`; error storage belum dibungkus rapi | Pesan error generik untuk semua kegagalan; `LocalFailure` untuk secure storage; hanya tipe Dio yang dipetakan | Test SEC-003 |
| SEC-004 | `FlutterSecureStorage` diakses langsung dan terduplikasi di halaman, provider, dan repository | Satu `ApiKeyStore` + `SecureApiKeyStore`; provider `apiKeyStoreProvider`/`apiKeyConfiguredProvider`; fake untuk test/demo | Test SEC-004; `FlutterSecureStorage` kini hanya di `api_key_store.dart` |
| SEC-005 | `LogInterceptor` selalu aktif; header/error masih tercetak; `debugPrint` monitoring & benchmark tanpa gate | Log hanya saat debug dengan header/body/response/error dimatikan; `Monitoring` hanya `runtimeType`; benchmark di-gate `kDebugMode` | Test SEC-005; `git grep debugPrint` |
| SEC-006 | Manifest belum eksplisit `allowBackup`, cleartext, network config; izin `AD_ID` dari Firebase terbawa | `allowBackup="false"`, `usesCleartextTraffic="false"`, `networkSecurityConfig` hanya CA sistem, `INTERNET` eksplisit, `AD_ID` dibuang | Manifest release gabungan; screenshot 04 |
| SEC-007 | APK/AAB release tidak di-obfuscate dan debug symbols belum dipisah | `--obfuscate --split-debug-info=build/symbols` di workflow dan build lokal; symbols diunggah sebagai artefak CI | Build APK/AAB + ukuran symbols; screenshot 04 |

Satu koreksi penting yang saya tulis jujur di laporan: **API key sudah
tersimpan di `flutter_secure_storage` sejak Week 10**, bukan plaintext di
`SharedPreferences`. Jadi SEC-001 bukan klaim "storage plaintext", melainkan
kebocoran tampilan di UI (prefill + tidak tersamar) dan akses storage yang
tersebar.

## Hasil verifikasi

Saya menjalankan pemeriksaan pada kode final:

| Pemeriksaan | Hasil |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | `Formatted 51 files (0 changed) in 0.45 seconds.` |
| `flutter analyze --fatal-infos` | `No issues found! (ran in 45.1s)` |
| `flutter test --no-pub --reporter compact` | `00:17 +53: All tests passed!` (42 test lama + 11 test keamanan) |
| `flutter build web --release --no-pub` | `√ Built build\web` |
| Build APK release lokal | `app-release.apk` 55.804.760 byte (53,2 MB) |
| Build AAB release lokal | `app-release.aab` 56.680.456 byte (54,1 MB) |
| Debug symbols | arm 2.544.940 / arm64 2.985.776 / x64 2.986.360 byte |
| Scan rahasia `lib/` | `0 temuan` |
| Manifest release | `versionCode="4"`, `versionName="1.0.1"`, `allowBackup="false"`, `usesCleartextTraffic="false"`, `networkSecurityConfig="@xml/network_security_config"`, `INTERNET` ada, `AD_ID` tidak ada |

Catatan lingkungan: format/analyze/test/web saya jalankan dengan Flutter
3.47.2, sedangkan build Android release lokal saya jalankan dengan Flutter
3.50.3 + Temurin 21 agar setara workflow CI (`stable`). Build release
mengeluarkan peringatan ELF DWARF dan menyarankan `--strip`; flag itu belum
saya uji dan saya catat sebagai risiko R-07. Workflow CI sudah diperbarui,
tetapi run GitHub Actions untuk commit Week 15 baru bisa diverifikasi setelah
saya push; tidak ada pemeriksaan CI yang dihapus atau di-bypass.

Bukti terminal:

![Sesi terminal: dart format 51 file 0 berubah, flutter analyze No issues found 45.1 detik, flutter test 53 test lulus](screenshots/03-verifikasi-test-terminal.png)

![Sesi terminal: scan rahasia 0 temuan, baris manifest release, ukuran APK/AAB dan debug symbols](screenshots/04-hardening-build-terminal.png)

## Tampilan aplikasi

Halaman Pengaturan saat API key dummy sudah tersimpan: status hanya
"API key tersimpan (disamarkan) di secure storage.", field kosong, ada tombol
Simpan dan Hapus, versi `1.0.1+4`.

![Halaman Pengaturan dengan status API key tersimpan disamarkan, field kosong, tombol Simpan dan Hapus, versi 1.0.1+4](screenshots/01-pengaturan-api-key-tersimpan.png)

Saat saya mengetik API key dummy `AIzaDummyWeek15Key000` di halaman yang sama,
input tampil sebagai titik-titik (masked) dan belum ada key tersimpan:

![Halaman Pengaturan dengan input API key tersamar berupa titik-titik, status belum ada API key tersimpan](screenshots/02-input-api-key-tersamar.png)

Semua screenshot memakai key dummy di mode demo web; tidak ada rahasia asli
yang ditampilkan atau disimpan di repo.

## Privasi dan minimalisasi data

- API key hanya di secure storage; UI tidak pernah menampilkan ulang nilainya.
- Tidak ada header, body, respons, atau error yang dicetak ke log; build
  release tidak memasang `LogInterceptor`.
- Pertanyaan AI dikirim ke Google Gemini tanpa backend perantara; riwayat chat
  tidak dipersistensikan ke SQLite/prefs oleh kode aplikasi.
- Izin `AD_ID` dibuang, backup dimatikan, dan event analytics hanya
  `screen_name=settings` saat Firebase aktif.
- Celah yang diakui: belum ada privacy notice/consent formal di aplikasi dan
  data yang diketik ke chat AI diproses pihak ketiga (R-09).

## Transparansi penggunaan AI

Saya memakai asisten AI untuk membantu meninjau kode, mengusulkan patch, dan
menyusun draf laporan. Saya tidak menerima semua sarannya:

- **Diterima:** `ApiKeyStore` terpusat, header `x-goog-api-key`, error
  generik, logging debug-only, manifest/network hardening, obfuscation +
  symbols, dan test keamanan.
- **Ditolak/dikoreksi:** klaim "API key plaintext di SharedPreferences"
  (tidak benar, sudah secure storage sejak Week 10), opsi
  `encryptedSharedPreferences: true` (sudah tidak ada di
  `flutter_secure_storage 11.2.0`), memindahkan key ke `--dart-define`,
  menyalin aplikasi repo referensi, serta menunda certificate pinning dan
  SQLCipher dengan risiko tercatat (R-02, R-03).
- **False negative AI yang saya temukan manual:** izin `AD_ID` di manifest
  gabungan, `debugPrint` di halaman benchmark, dan peringatan ELF DWARF dari
  log build.

Ringkasan prompt, daftar lengkap saran yang ditolak, dan checklist verifikasi
manual ada di [`docs/security-review.md`](docs/security-review.md) bagian 6.

## Risiko yang saya terima

Tidak semua risiko hilang. Yang saya terima secara sadar dan tindak lanjutnya
tercatat di [`docs/risk-register.md`](docs/risk-register.md):

- APK/AAB masih memakai debug signing key (R-01).
- Belum ada certificate pinning ke Gemini/JSONPlaceholder (R-02).
- SQLite catatan belum dienkripsi di level aplikasi (R-03).
- API key tetap di sisi klien/BYOK tanpa backend (R-04).
- Belum ada bukti runtime di perangkat Android nyata (R-05).
- Izin transitif Firebase `ACCESS_ADSERVICES_*` masih ada meski `AD_ID` sudah
  dibuang (R-06).
- Peringatan ELF DWARF/`--strip` belum tuntas (R-07).
- Dependensi usang dan belum ada scanner CVE otomatis (R-08).
- Belum ada privacy notice/consent formal untuk chat AI (R-09).
- Firebase/Play Console belum terhubung (R-10).

## Keterbatasan yang jujur

1. **Tidak ada perangkat/emulator Android** di lingkungan saya
   (`adb devices` kosong, tidak ada AVD), jadi saya tidak bisa menunjukkan
   bukti `run-as`, `logcat`, instalasi APK, atau uji Keystore nyata. Test
   secure storage memakai mock `FlutterSecureStorage.setMockInitialValues`.
2. **Build release memakai debug keystore** dan hanya untuk praktikum.
3. **Peringatan ELF DWARF** masih muncul pada build Flutter 3.50.3; `--strip`
   belum tersedia di bantuan flag yang saya cek dan belum diuji.
4. **Tidak ada scanner SAST/CVE otomatis**; saya hanya memakai
   `flutter pub outdated` (4 dependensi langsung tertinggal) dan tinjauan
   manual.
5. **CI GitHub Actions Week 15 belum diverifikasi** karena push dilakukan
   manual setelah commit; verifikasi lokal setara CI sudah lulus.
6. **Firebase dan Play Console belum tersedia**, sama seperti Week 14.

## Refleksi singkat

- **Apa yang paling berubah?** Ternyata masalah terbesar bukan "key tidak
  aman di storage", tetapi key terlihat di layar, ikut tercetak di log, dan
  tersebar aksesnya. Threat model membantu saya melihat urutan prioritas.
- **Keputusan tersulit?** Menahan diri dari menambah dependensi besar
  (SQLCipher, pinning) dan mencatatnya sebagai risiko diterima daripada
  mengejar klaim "aman" yang tidak terbukti.
- **Kalau ada waktu/perangkat:** saya akan menjalankan instrumentation test di
  emulator Android, memeriksa logcat/run-as, menguji `--strip`, dan
  memverifikasi artefak CI setelah push.

## Menjalankan

```bash
cd 12-week-12-testing-quality-assurance/week12_testing
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test
flutter build apk --release --obfuscate --split-debug-info=build/symbols
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

Untuk melihat UI di Chrome dengan data demo (tanpa rahasia asli), jalankan
aplikasi web lalu buka URL dengan query `?demo=`:

```bash
flutter run -d chrome
# di tab Chrome yang terbuka, tambahkan salah satu query berikut ke URL:
#   ?demo=settings-secure   (API key dummy sudah tersimpan, UI hanya status)
#   ?demo=settings          (field kosong untuk mencoba input tersamar)
```

Alternatif tanpa `flutter run`: setelah `flutter build web --release`, sajikan
folder `build/web` dengan server statis lokal (misalnya
`python -m http.server 8000 --directory build/web`) lalu buka
`http://localhost:8000/?demo=settings-secure` di Chrome.

Sumber acuan: jobsheet JTI Polinema Week 15
(<https://jti-polinema.github.io/flutter-codelab/15-minggu-15-secure-mobile-development/index.html>).
Repo referensi hanya saya pakai sebagai pembanding ide; kode, identitas, dan
bukti di folder ini berasal dari aplikasi saya sendiri.
