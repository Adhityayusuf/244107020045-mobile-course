# Security Review - Week 15 Secure Mobile Development

| Item | Nilai |
|---|---|
| Aplikasi yang ditinjau | `week12_testing` (bukan aplikasi dari repo referensi) |
| Versi setelah hardening | `1.0.1+4` (sebelumnya `1.0.0+3`) |
| Tanggal tinjauan | 17 Desember 2026 |
| Penyusun | M.Adhitya Yusuf Al-Ayyubi (NIM 244107020045, TI-2H) |
| Cakupan | Kode Dart, test, manifest Android, konfigurasi jaringan, workflow build |
| Dokumen terkait | [`threat-model.md`](threat-model.md), [`risk-register.md`](risk-register.md) |

## 1. Ringkasan eksekutif

Saya meninjau aplikasi yang sudah ada (project `week12_testing` yang dipakai
sejak Week 12-14) lalu memperbaiki **7 temuan keamanan** dengan perubahan kode
dan konfigurasi yang nyata. Tidak ada pemeriksaan CI yang dihapus atau
di-bypass; `dart format`, `flutter analyze --fatal-infos`, dan `flutter test`
tetap menjadi gerbang wajib.

Hal terpenting yang perlu dinyatakan jujur di awal:

- **API key AI sudah tersimpan di `flutter_secure_storage` sejak Week 10**,
  bukan di `SharedPreferences` biasa. Temuan SEC-001 bukan klaim "API key
  tersimpan plaintext di storage", melainkan **field Pengaturan di-prefill
  dengan nilai key dan ditampilkan tanpa disamarkan**, sehingga key terlihat di
  layar dan tersebar akses langsung ke secure storage di beberapa file.
- Hardening utama: UI key disamarkan dan tidak pernah menampilkan ulang nilai,
  key dikirim lewat header (bukan query string), error mentah diredaksi, akses
  storage dipusatkan di satu `ApiKeyStore`, logging hanya debug dan tanpa
  header/body/error, manifest/network config dikeraskan, izin `AD_ID` dibuang,
  serta build release di-obfuscate dengan debug symbols terpisah.
- Bukti yang tersedia berasal dari test, scan statis, manifest release
  gabungan, log build nyata, dan screenshot web. **Tidak ada bukti runtime di
  perangkat Android** karena tidak ada perangkat/emulator/AVD yang tersedia.

## 2. Metode dan sumber bukti

1. Membaca kode/alur data aplikasi dan membandingkan dengan jobsheet Week 15
   serta OWASP Mobile Top 10 2024.
2. Menyusun threat model dan risk register (lihat dua dokumen terkait).
3. Menerapkan hardening minimal, lalu menambah 11 test di
   `test/security_test.dart` (total 53 test bersama 42 test lama).
4. Memverifikasi dengan:
   - `dart format --output=none --set-exit-if-changed lib test`
   - `flutter analyze --fatal-infos`
   - `flutter test --no-pub --reporter compact`
   - scan pola rahasia dengan `git grep --untracked` pada `lib/`
   - build web release, APK release, dan AAB release
   - pemeriksaan manifest release gabungan di
     `build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml`
   - `flutter pub outdated` (bukan scanner kerentanan)
5. Memeriksa ulang setiap saran AI secara manual sebelum diterima; saran yang
   salah atau tidak sesuai versi plugin ditolak dan dicatat di Bagian 6.

## 3. Pemetaan OWASP Mobile Top 10 (2024)

| Kategori | Relevansi di aplikasi ini | Status setelah hardening | Bukti / sisa risiko |
|---|---|---|---|
| **M1 Improper Credential Usage** | API key Gemini adalah kredensial utama; tidak ada kredensial di kode sumber | Sebagian besar dimitigasi | SEC-001, SEC-002, SEC-004; key di secure storage, UI disamarkan, dikirim via header. Model BYOK tanpa backend tetap risiko diterima R-04 |
| **M2 Inadequate Supply Chain Security** | Banyak dependensi Flutter/Firebase; build CI memakai lockfile | Belum penuh | `pubspec.lock` di-commit, CI read-only; belum ada scanner CVE; 4 dependensi langsung tertinggal (R-08) |
| **M3 Insecure Authentication/Authorization** | Aplikasi praktikum tidak punya akun/login nyata; akses sepenuhnya lokal | Tidak berlaku penuh | Tidak ada sesi/server auth untuk dibobol; bila fitur akun ditambah, perlu tinjauan baru |
| **M4 Insufficient Input/Output Validation** | Input pengguna dikirim sebagai JSON ke Gemini; respons AI diparse bertipe ketat | Sebagian | Parsing `candidates`/`parts` memakai pengecekan tipe dan error generik; prompt injection dan pertanyaan berisi data pribadi tetap risiko R-09 |
| **M5 Insecure Communication** | HTTP ke JSONPlaceholder dan Gemini | Sebagian besar dimitigasi | `usesCleartextTraffic="false"`, `networkSecurityConfig` hanya CA sistem, HTTPS; certificate pinning belum ada (R-02) |
| **M6 Inadequate Privacy Controls** | Catatan lokal, chat AI, event analytics, izin Advertising ID | Sebagian besar dimitigasi | `AD_ID` dibuang, backup dimatikan, data minimization (Bagian 5); belum ada privacy notice/consent formal (R-09) |
| **M7 Insufficient Binary Protections** | APK/AAB bisa diunduh/dibongkar | Sebagian | `--obfuscate --split-debug-info` di build lokal dan workflow; peringatan ELF DWARF masih ada (R-07) |
| **M8 Security Misconfiguration** | Manifest, logging, opsi build | Dimitigasi | SEC-005, SEC-006; logging debug-only, manifest eksplisit, `allowBackup=false`, cleartext ditolak |
| **M9 Insecure Data Storage** | API key, catatan SQLite, preferensi | Sebagian | Key di secure storage, backup dimatikan; SQLite belum dienkripsi di level aplikasi (R-03) |
| **M10 Insufficient Cryptography** | Enkripsi key diserahkan ke `flutter_secure_storage`/Keystore | Sesuai untuk lingkup ini | Tidak ada kriptografi buatan sendiri; `AndroidOptions()` default kuat di v11.2.0 (RSA-OAEP SHA-256 + AES-GCM); tidak memakai opsi lama `encryptedSharedPreferences` yang sudah tidak ada |

## 4. Temuan dan perbaikan

Format: **lokasi**, **sebelum**, **sesudah**, **dampak**, **kemungkinan**,
**severity**, **status**, **verifikasi**.

### SEC-001 - API key ditampilkan ulang dan di-prefill di halaman Pengaturan

- **Lokasi:** `lib/pages/settings_page.dart` (sebelumnya) dan
  `test/security_test.dart` grup SEC-001.
- **Sebelum:** `TextEditingController(text: apiKeyAsync.value ?? '')` mengisi
  field dengan API key tersimpan; `TextField` tidak memakai `obscureText` dan
  hint menampilkan pola `AIzaSy...`. Siapa pun yang melihat layar atau
  screenshot Pengaturan bisa membaca key.
- **Sesudah:**
  ```dart
  final _apiKeyCtrl = TextEditingController();
  // ...
  TextField(
    key: const Key('api-key-field'),
    controller: _apiKeyCtrl,
    obscureText: true,
    enableSuggestions: false,
    autocorrect: false,
    // ...
  )
  ```
  Field selalu mulai kosong, status hanya "API key tersimpan (disamarkan) di
  secure storage." / "Belum ada API key tersimpan...", input langsung
  dikosongkan setelah disimpan (`_apiKeyCtrl.clear()`), dan tombol `Hapus`
  tersedia bila key ada. Controller dibuat sekali di `State` dan di-dispose.
- **Dampak:** Tinggi (penyalahgunaan API key). **Kemungkinan:** Tinggi (layar
  sering dibuka untuk mengatur key). **Severity:** Tinggi.
- **Status:** Diperbaiki.
- **Verifikasi:** test "input tersamar dan key tersimpan tidak di-prefill" dan
  "simpan dan hapus key lewat store memperbarui status"; screenshot
  `02-input-api-key-tersamar.png` (key dummy tampil sebagai titik-titik) dan
  `01-pengaturan-api-key-tersimpan.png` (status tersimpan tanpa nilai key).

### SEC-002 - API key dikirim lewat query string `?key=`

- **Lokasi:** `lib/features/ai/data/repositories/ai_repository_impl.dart`.
- **Sebelum:**
  ```dart
  dio.post(
    'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$apiKey',
    // ...
  )
  ```
- **Sesudah:**
  ```dart
  static const _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent';
  // ...
  dio.post(
    _endpoint,
    // ...
    options: Options(
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': apiKey,
      },
    ),
  )
  ```
- **Dampak:** Tinggi (key bisa tercatat di log proxy/server/riwayat jaringan).
  **Kemungkinan:** Tinggi sebelum perbaikan. **Severity:** Tinggi.
- **Status:** Diperbaiki.
- **Verifikasi:** test SEC-002 memeriksa header `x-goog-api-key` berisi key,
  `queryParameters.containsKey('key')` false, query kosong, dan key tidak
  muncul di URL.

### SEC-003 - Pesan error mentah membocorkan detail internal

- **Lokasi:** `lib/features/ai/data/repositories/ai_repository_impl.dart`.
- **Sebelum:** catch-all mengembalikan `NetworkFailure('Terjadi kesalahan: $e')`;
  kegagalan membaca secure storage belum dibungkus error ramah; typo
  `_riendlyDioMessage` juga membuat pemetaan pesan sulit dibaca.
- **Sesudah:** catch-all mengembalikan pesan konstan
  `'Terjadi kesalahan pada layanan AI. Coba lagi nanti.'`; kegagalan baca
  storage menjadi `LocalFailure` generik; `_friendlyDioMessage` hanya
  memetakan tipe `DioException` ke pesan tetap. Tidak ada pesan exception,
  respons mentah, atau key yang diteruskan ke UI.
- **Dampak:** Sedang. **Kemungkinan:** Sedang. **Severity:** Sedang.
- **Status:** Diperbaiki.
- **Verifikasi:** tiga test SEC-003 (Dio connection error, respons AI tidak
  valid, gagal baca secure storage) dan test "API key kosong gagal lokal tanpa
  memanggil jaringan" (adapter tidak dipanggil).

### SEC-004 - Akses `flutter_secure_storage` tersebar dan sulit diuji

- **Lokasi:** `lib/core/security/api_key_store.dart` (baru),
  `lib/data/providers.dart`, `lib/features/ai/presentation/pages/ai_chat_page.dart`,
  `lib/features/ai/presentation/providers/ai_providers.dart`,
  `lib/features/ai/data/repositories/ai_repository_impl.dart`,
  `lib/pages/settings_page.dart`, `lib/data/preview_fakes.dart`.
- **Sebelum:** `SettingsPage`, `AiChatPage`, dan `AiRepositoryImpl` sama-sama
  membuat/membaca `FlutterSecureStorage` dan menulis key `'ai_api_key'`
  sendiri-sendiri. Tidak ada abstraksi untuk test, dan halaman chat memegang
  logika pembacaan key.
- **Sesudah:** satu antarmuka `ApiKeyStore` + implementasi `SecureApiKeyStore`
  (key `ai_api_key`, trim, kosong = hapus). Provider
  `apiKeyStoreProvider`/`apiKeyConfiguredProvider` menjadi satu-satunya pintu.
  Widget hanya tahu status `bool`, bukan nilai key. `InMemoryApiKeyStore`
  tersedia untuk test/demo. `git grep` menunjukkan `FlutterSecureStorage` di
  `lib/` kini hanya ada di `lib/core/security/api_key_store.dart`.
- **Dampak:** Sedang (risiko inkonsistensi/regresi penyimpanan). **Kemungkinan:**
  Sedang. **Severity:** Sedang.
- **Status:** Diperbaiki.
- **Verifikasi:** dua test SEC-004 (trim/read/hasKey/clear dan nilai tersimpan
  di entri `ai_api_key`); test widget SEC-001 memakai store yang sama.

### SEC-005 - Logging jaringan/debug mencetak data sensitif di build release

- **Lokasi:** `lib/data/api_client.dart`, `lib/core/monitoring.dart`,
  `lib/features/performance/presentation/pages/performance_benchmark_page.dart`.
- **Sebelum:** `createDio` selalu memasang
  `LogInterceptor(requestBody: false, responseBody: false)`; header request
  (termasuk `x-goog-api-key` setelah SEC-002) dan error masih bisa tercetak.
  `Monitoring` memakai `debugPrint` tanpa gate dan pernah mencetak `$error`;
  halaman benchmark juga memanggil `debugPrint` tanpa gate.
- **Sesudah:** `createDio({String baseUrl = apiBaseUrl, bool? enableLogging})`
  hanya memasang `LogInterceptor` bila `enableLogging ?? kDebugMode`, dengan
  `requestHeader/requestBody/responseHeader/responseBody/error` semuanya
  `false`. `Monitoring._log` hanya `debugPrint` saat `kDebugMode`, log error
  hanya `error.runtimeType`, dan benchmark membungkus `debugPrint` dengan
  `if (kDebugMode)`. Build release tidak memasang interceptor log.
- **Dampak:** Tinggi (kebocoran key/isi chat ke log). **Kemungkinan:** Tinggi
  sebelum perbaikan. **Severity:** Tinggi.
- **Status:** Diperbaiki.
- **Verifikasi:** dua test SEC-005 (`enableLogging: false` tidak memasang
  interceptor; saat `true`, semua field pencetakan header/body/error `false`);
  `git grep --untracked debugPrint lib` hanya menemukan dua lokasi yang
  di-gate `kDebugMode`.

### SEC-006 - Manifest rilis belum dikeraskan dan membawa izin `AD_ID`

- **Lokasi:** `android/app/src/main/AndroidManifest.xml`,
  `android/app/src/main/res/xml/network_security_config.xml` (baru).
- **Sebelum:** manifest hanya mendeklarasikan aplikasi/activity tanpa
  `allowBackup`, `usesCleartextTraffic`, `networkSecurityConfig`, atau
  `INTERNET` eksplisit; izin `com.google.android.gms.permission.AD_ID` dari
  dependensi Firebase Analytics terbawa ke manifest gabungan.
- **Sesudah:**
  ```xml
  <uses-permission android:name="android.permission.INTERNET"/>
  <uses-permission android:name="com.google.android.gms.permission.AD_ID" tools:node="remove"/>
  <application
      ...
      android:allowBackup="false"
      android:usesCleartextTraffic="false"
      android:networkSecurityConfig="@xml/network_security_config">
  ```
  `network_security_config.xml` menolak cleartext dan hanya memercayai
  `system` trust anchor (tanpa CA pengguna/proxy debug).
- **Dampak:** Sedang-Tinggi (backup data, cleartext, pelacakan iklan).
  **Kemungkinan:** Sedang. **Severity:** Sedang.
- **Status:** Diperbaiki.
- **Verifikasi:** manifest release gabungan menunjukkan
  `android:allowBackup="false"`,
  `android:networkSecurityConfig="@xml/network_security_config"`,
  `android:usesCleartextTraffic="false"`, `android.permission.INTERNET`, dan
  **tidak ada** `com.google.android.gms.permission.AD_ID`. Izin transitif lain
  yang masih tersisa dicatat di R-06.
- **Catatan:** ini diverifikasi lewat manifest dan build, bukan unit test,
  karena test Dart tidak membaca manifest Android.

### SEC-007 - Build release tidak di-obfuscate dan debug symbols tidak dipisah

- **Lokasi:** `.github/workflows/flutter-ci.yml` dan proses build lokal.
- **Sebelum:** workflow hanya menjalankan `flutter build apk --release` dan
  `flutter build appbundle --release`; artefak hanya APK/AAB, tanpa pemisahan
  debug symbols.
- **Sesudah:** kedua perintah build memakai
  `--obfuscate --split-debug-info=build/symbols`, dan langkah upload artefak
  menyertakan `build/symbols/` (retention 7 hari, `if-no-files-found: error`).
  Build lokal setara CI (Flutter 3.50.3 + Temurin 21) menghasilkan:
  - `app-release.apk` 55.804.760 byte (53,2 MB)
  - `app-release.aab` 56.680.456 byte (54,1 MB)
  - `app.android-arm.symbols` 2.544.940 byte,
    `app.android-arm64.symbols` 2.985.776 byte,
    `app.android-x64.symbols` 2.986.360 byte
- **Dampak:** Sedang (membuka nama kelas/logika). **Kemungkinan:** Sedang.
  **Severity:** Sedang.
- **Status:** Diperbaiki (dengan catatan R-07).
- **Verifikasi:** build APK/AAB lokal sukses dan file symbols ada; manifest
  release `versionCode="4"`, `versionName="1.0.1"`. Build mengeluarkan
  peringatan:
  `Warning: The generated ELF library contains unobfuscated DWARF debugging
  information... To avoid this, use --strip to remove it.` Flag `--strip` belum
  tersedia di `flutter build apk --help` yang saya cek dan belum saya uji,
  sehingga risiko ini saya catat eksplisit di R-07.
- **Catatan CI:** workflow sudah diperbarui, tetapi run GitHub Actions untuk
  Week 15 baru bisa diverifikasi setelah saya push. Yang sudah terverifikasi
  adalah build lokal dengan Flutter 3.50.3 + Temurin 21 (setara lingkungan CI).

## 5. Privacy review dan data minimization

### 5.1 Inventaris data

| Data | Tujuan | Penyimpanan | Retensi | Dibagikan ke |
|---|---|---|---|---|
| API key Gemini | Autentikasi request AI | `flutter_secure_storage` (`ai_api_key`) | Sampai pengguna menekan Hapus atau data aplikasi dihapus | Google Gemini (header `x-goog-api-key`) |
| Judul/isi/status catatan | Fitur catatan offline | SQLite lokal | Sampai pengguna menghapus catatan/data aplikasi | Tidak dibagikan |
| Pertanyaan dan jawaban chat AI | Fitur tanya AI | State Riverpod di memori (tidak ditemukan penyimpanan ke SQLite/prefs) | Selama sesi/aplikasi berjalan | Pertanyaan dikirim ke Google Gemini; jawaban dikembalikan dari Gemini |
| Tema gelap, waktu terakhir dibuka | Preferensi UX | `SharedPreferences` | Sampai data aplikasi dihapus | Tidak dibagikan |
| Log monitoring lokal | Diagnostik saat Firebase belum ada | Memori, maksimal 50 entri | Selama proses aplikasi hidup | Tidak dibagikan |
| Event `beta_feedback_sent` | Analitik beta | Lokal bila Firebase belum siap; Firebase Analytics bila dikonfigurasi | Lokal: memori; Firebase: sesuai kebijakan layanan | Firebase Analytics hanya bila proyek dikonfigurasi (saat ini belum) |
| Advertising ID | Tidak ada kebutuhan iklan | — | — | Izin `AD_ID` sudah dihapus dari manifest gabungan |
| Backup aplikasi | — | Mekanisme backup Android | — | Dimatikan (`allowBackup="false"`) |

Izin yang tersisa di manifest release gabungan: `INTERNET`,
`ACCESS_NETWORK_STATE`, `WAKE_LOCK`, `ACCESS_ADSERVICES_ATTRIBUTION`,
`ACCESS_ADSERVICES_AD_ID`, `BIND_GET_INSTALL_REFERRER_SERVICE`, dan izin
dinamis internal aplikasi. Tidak ada izin lokasi, kontak, kamera, mikrofon,
atau penyimpanan eksternal yang dideklarasikan aplikasi. Izin transitif
Firebase yang tersisa tidak dipakai kode aplikasi dan dicatat di R-06.

### 5.2 Keputusan minimalisasi data

- **API key tidak pernah ditampilkan ulang** di UI setelah disimpan; halaman
  Pengaturan hanya menampilkan status boolean.
- **Tidak ada logging header, body, response, atau error** ke konsol; build
  release tidak memasang `LogInterceptor`.
- **Pesan error generik** mencegah data respons/path masuk ke UI atau log.
- **`AD_ID` dibuang** karena aplikasi tidak memakai iklan/atribusi.
- **Backup dimatikan** agar data catatan/preferensi tidak ikut keluar lewat
  backup perangkat.
- **Event analytics hanya `screen_name=settings`**, tanpa isi catatan, email,
  atau identitas pengguna.
- **Chat AI tidak dipersistensikan** oleh kode aplikasi; pengguna tetap perlu
  tahu bahwa pertanyaan dikirim ke Google Gemini saat fitur dipakai.

### 5.3 Catatan kepatuhan dan celah yang diakui

Aplikasi ini adalah prototipe praktikum, bukan layanan produksi. Data
minimization sudah diterapkan, tetapi **belum ada privacy notice/consent
formal** di dalam aplikasi, belum ada mekanisme ekspor/penghapusan data
terstruktur, dan belum ada perjanjian pemrosesan data dengan penyedia pihak
ketiga. Untuk konteks UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi,
sebelum dipublikasikan saya perlu menambahkan pemberitahuan privasi, dasar
pemrosesan, kebijakan retensi, dan memastikan tidak ada data pribadi nyata yang
diketik ke chat AI. Celah ini dicatat sebagai R-09.

## 6. Transparansi penggunaan AI

Saya memakai asisten AI untuk membantu meninjau kode, mengusulkan patch, dan
menyusun draf dokumen. Chat lengkap tidak disimpan di repo; berikut ringkasan
yang saya gunakan dan bagaimana saya memverifikasinya.

### 6.1 Prompt (ringkasan yang disusun ulang)

> "Tinjau project Flutter `week12_testing` untuk jobsheet Week 15 Secure
> Mobile Development dan OWASP Mobile Top 10 2024. Temukan masalah keamanan
> nyata dengan bukti file/baris, usulkan hardening minimal yang tidak merusak
> 42 test yang sudah ada, tambahkan test untuk perilaku keamanan, dan jangan
> mengklaim bukti perangkat/runtime yang tidak tersedia. Pisahkan temuan yang
> sudah ada dari yang belum."

### 6.2 Saran AI yang diterima

- Memusatkan akses API key ke satu `ApiKeyStore` dan menambah fake untuk test.
- Mengirim API key lewat header `x-goog-api-key`, bukan query string.
- Mengganti pesan error mentah dengan pesan generik dan membungkus kegagalan
  baca secure storage.
- Mematikan `LogInterceptor` di release dan menonaktifkan header/body/error
  logging; membatasi `debugPrint` ke `kDebugMode`.
- Mengaktifkan `--obfuscate --split-debug-info=build/symbols` dan
  mengunggah symbols sebagai artefak CI.
- Menambahkan test keamanan di `test/security_test.dart`.

### 6.3 Saran AI yang ditolak/dikoreksi

| Saran/klaim | Keputusan | Alasan dan bukti |
|---|---|---|
| "API key masih disimpan plaintext di SharedPreferences" | **Ditolak/dikoreksi** | Kode Week 10 sudah memakai `flutter_secure_storage`; temuan yang benar adalah UI prefill/tidak tersamar dan akses storage yang tersebar (SEC-001, SEC-004) |
| Memakai `encryptedSharedPreferences: true` di `AndroidOptions` | **Ditolak** | Opsi itu sudah tidak ada di `flutter_secure_storage 11.2.0`; default `AndroidOptions()` di versi ini memakai RSA-OAEP SHA-256 + AES-GCM. Diverifikasi saat compile/test |
| Memindahkan API key ke `--dart-define` atau konstanta | **Ditolak** | Tetap bisa diekstrak dari build dan membuat key tidak bisa diatur pengguna; bertentangan dengan model BYOK dan tidak menyelesaikan penyimpanan |
| Menghapus `flutter_secure_storage` dan memakai `SharedPreferences` | **Ditolak** | Itu justru menurunkan perlindungan kredensial |
| Certificate pinning untuk Gemini dan JSONPlaceholder sekarang | **Ditunda/diterima risikonya** | Rotasi sertifikat Google dan endpoint demo eksternal berisiko membuat aplikasi tidak bisa dipakai; kontrol HTTPS + CA sistem dipakai, risiko dicatat R-02 |
| Enkripsi SQLite dengan SQLCipher sekarang | **Ditunda/diterima risikonya** | Menambah dependensi dan migrasi database untuk data praktikum yang berada di sandbox aplikasi; dicatat R-03 |
| Menyalin aplikasi/identitas repo referensi | **Ditolak** | Portofolio harus memakai aplikasi dan identitas sendiri; repo referensi hanya inspirasi |

### 6.4 False negative AI yang ditemukan manual

- Izin `AD_ID` dari Firebase Analytics tidak disebut AI pada tinjauan awal;
  saya menemukannya saat memeriksa manifest release gabungan.
- `debugPrint` benchmark di halaman performa juga terlewat pada tinjauan awal;
  saya menemukannya lewat `git grep debugPrint lib`.
- Peringatan ELF DWARF dan flag `--strip` baru terlihat dari log build nyata,
  bukan dari tinjauan kode.

### 6.5 Checklist verifikasi manual

- [x] Baca ulang setiap diff sebelum di-commit.
- [x] `dart format --output=none --set-exit-if-changed lib test` -> 51 file, 0 berubah.
- [x] `flutter analyze --fatal-infos` -> `No issues found!`.
- [x] `flutter test` -> 53 test lulus (42 lama + 11 baru).
- [x] Scan pola rahasia di `lib/` (API key Google, private key, password/secret) -> 0 temuan.
- [x] `git grep FlutterSecureStorage lib` -> hanya di `api_key_store.dart`.
- [x] `git grep debugPrint lib` -> hanya dua lokasi, keduanya di-gate `kDebugMode`.
- [x] Periksa manifest release gabungan dan isi `network_security_config.xml`.
- [x] Build web release, APK release, AAB release; cek ukuran dan file symbols.
- [x] Ambil screenshot UI web dengan key dummy, tanpa rahasia nyata.
- [ ] Uji di perangkat/emulator Android nyata (tidak tersedia).
- [ ] Jalankan ulang CI GitHub Actions setelah push (belum dilakukan saat laporan ditulis).

## 7. Bukti verifikasi

| Pemeriksaan | Hasil | Catatan |
|---|---|---|
| Format | `Formatted 51 files (0 changed) in 0.45 seconds.` | Flutter 3.47.2 |
| Analisis statis | `No issues found! (ran in 45.1s)` | `--fatal-infos` |
| Test | `00:17 +53: All tests passed!` | 42 test lama + 11 test keamanan |
| Build web | `√ Built build\web` | Release, untuk screenshot |
| Build APK release | `app-release.apk` 55.804.760 byte (53,2 MB) | Flutter 3.50.3 + Temurin 21, `--obfuscate --split-debug-info=build/symbols` |
| Build AAB release | `app-release.aab` 56.680.456 byte (54,1 MB) | Sama seperti APK |
| Symbols | arm 2.544.940 / arm64 2.985.776 / x64 2.986.360 byte | Tidak di-commit; diunggah sebagai artefak CI |
| Manifest release | `allowBackup="false"`, `usesCleartextTraffic="false"`, `networkSecurityConfig="@xml/network_security_config"`, `INTERNET` ada, `AD_ID` tidak ada | `versionCode="4"`, `versionName="1.0.1"` |
| Scan rahasia `lib/` | `0 temuan` | `git grep --untracked` pola key/private key/password/secret |
| Dependensi | 4 langsung tertinggal, 14 transitif lebih lama | `flutter pub outdated`; bukan scanner CVE |
| Perangkat Android | Tidak ada (`adb devices` kosong, tidak ada AVD) | Tidak ada bukti runtime Android |

## 8. Keterbatasan (jujur)

1. **Tidak ada verifikasi runtime Android.** Saya tidak bisa membuktikan
   perilaku Keystore nyata, `run-as`, `logcat`, atau backup di perangkat.
   Test secure storage memakai mock plugin (`setMockInitialValues`).
2. **Build release lokal memakai debug signing key** karena keystore produksi
   belum ada. APK/AAB ini hanya untuk praktikum, bukan unggahan Play Store.
3. **Peringatan ELF DWARF** masih muncul pada build Flutter 3.50.3; `--strip`
   belum diuji dan belum ada di bantuan flag yang saya cek.
4. **Tidak ada scanner kerentanan otomatis** (SAST/dependency audit); hanya
   `flutter pub outdated` dan tinjauan manual.
5. **Izin transitif Firebase** `ACCESS_ADSERVICES_*` dan install-referrer masih
   ada di manifest gabungan meski `AD_ID` sudah dibuang.
6. **CI GitHub Actions Week 15 belum diverifikasi** karena saya belum push;
   verifikasi lokal sudah dijalankan dengan toolchain setara CI.
7. **Firebase/Play Console belum tersedia**, jadi telemetry, Crashlytics, dan
   distribusi Internal testing belum diuji.
8. **Risiko yang diterima** (BYOK tanpa backend, tanpa pinning, SQLite tanpa
   enkripsi aplikasi, tanpa privacy notice formal, debug signing) tidak
   dihilangkan; semuanya tercatat eksplisit di
   [`risk-register.md`](risk-register.md).
