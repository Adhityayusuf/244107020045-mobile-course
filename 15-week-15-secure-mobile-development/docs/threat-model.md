# Threat Model - Week 15 Secure Mobile Development

| Item | Nilai |
|---|---|
| Aplikasi yang ditinjau | `week12_testing` (aplikasi jurnal/notes + chat AI, hasil evolusi Week 10-14) |
| Versi | `1.0.1+4` |
| Tanggal tinjauan | 17 Desember 2026 |
| Penyusun | M.Adhitya Yusuf Al-Ayyubi (NIM 244107020045, TI-2H) |
| Metode | Tinjauan aset dan aliran data, pemetaan ancaman, lalu kontrol + risiko residual |

Dokumen ini menjelaskan aset apa yang saya lindungi, siapa yang bisa
mengancamnya, dan kontrol apa yang benar-benar ada di kode setelah hardening
Week 15. Angka risiko di sini adalah penilaian kualitatif untuk konteks
aplikasi praktikum, bukan hasil pemindaian otomatis atau audit independen.

## 1. Ruang lingkup dan batas kepercayaan

**Termasuk:**

- Aplikasi Flutter di `12-week-12-testing-quality-assurance/week12_testing`.
- Penyimpanan lokal: SQLite catatan, `SharedPreferences` (tema dan waktu
  terakhir dibuka), dan `flutter_secure_storage` untuk API key AI.
- Panggilan jaringan: JSONPlaceholder (data demo) dan Google Gemini API
  (`generativelanguage.googleapis.com`).
- Lapisan monitoring lokal (`Monitoring`) dan kesiapan Firebase
  Crashlytics/Analytics.
- Konfigurasi build Android dan artefak rilis (APK, AAB, debug symbols).

**Tidak termasuk:**

- Server Google Gemini, JSONPlaceholder, dan infrastruktur Firebase/Play.
- Keamanan sistem operasi dan perangkat: perangkat root, bootloader terbuka,
  malware dengan hak akses istimewa, atau serangan fisik pada perangkat.
- Seluruh rantai pasok dependensi (hanya versi langsung yang dicek dengan
  `flutter pub outdated`; tidak ada scanner CVE otomatis).
- Aplikasi web hasil `flutter build web` sebagai target produksi. Web hanya
  dipakai untuk demo/screenshot; temuan Android tidak otomatis berlaku untuk
  deployment web.
- Play Console, akun Firebase, dan perangkat/emulator Android (tidak tersedia
  di lingkungan saya).

## 2. Aset

| ID | Aset | Klasifikasi | Lokasi | Pemilik/kepentingan |
|---|---|---|---|---|
| A-01 | API key Google Gemini | Rahasia | `flutter_secure_storage` (`ai_api_key`), Keystore di Android | Pengguna; kebocoran berarti pemakaian kuota/biaya |
| A-02 | Isi dan judul catatan | Pribadi/pengguna | SQLite lokal | Pengguna; privasi dan integritas data |
| A-03 | Pertanyaan dan jawaban chat AI | Pribadi/pengguna | State Riverpod di memori; pertanyaan dikirim ke Gemini | Pengguna; bisa memuat data pribadi yang diketik sendiri |
| A-04 | Preferensi aplikasi (tema, waktu terakhir dibuka) | Internal | `SharedPreferences` | Pengguna; dampak rendah |
| A-05 | Log monitoring lokal | Internal | Memori, maksimal 50 entri | Pengembang; tidak boleh memuat token/data pribadi |
| A-06 | Artefak rilis dan debug symbols | Rahasia/internal | `build/app/outputs/`, `build/symbols/`, artefak CI `android-builds` | Pengembang; symbols membantu membaca stack trace dan tidak boleh tersebar publik |
| A-07 | Manifest, izin, dan konfigurasi jaringan | Integritas/privasi | `android/app/src/main/AndroidManifest.xml`, `res/xml/network_security_config.xml` | Pengguna dan pengembang |
| A-08 | Kode sumber, workflow CI, dan file kredensial build | Rahasia/integritas | Repo Git, `.github/workflows/flutter-ci.yml`, file lokal yang di-ignore | Pengembang; keystore/`key.properties`/`.env` tidak boleh masuk Git |
| A-09 | Backup data aplikasi | Pribadi | Mekanisme backup Android | Pengguna; dimatikan untuk aplikasi ini |

## 3. Aktor ancaman

| Aktor | Kemampuan | Contoh ancaman |
|---|---|---|
| Pengguna lain di sekitar perangkat | Melihat layar, mengakses perangkat tanpa izin | Mengintip API key di halaman Pengaturan; membaca catatan |
| Penyerang jaringan / proxy | Mengubah atau melihat lalu lintas yang tidak terlindungi | MITM, menangkap API key di URL, menyadap respons |
| Aplikasi jahat di perangkat | Membaca data yang bocor lewat izin/backup/log | Mengakses Advertising ID, membaca backup, membaca log publik |
| Penyerang yang merekayasa balik APK/AAB | Mengunduh artefak publik, membongkar binary | Mencari API key di kode, membaca nama simbol/kelas |
| Layanan pihak ketiga | Menerima data yang dikirim aplikasi | Pertanyaan pengguna diproses Google Gemini; telemetri bila Firebase aktif |
| Developer/AI assistant | Menulis kode, mengubah dependensi/workflow | Menambah dependensi atau izin tanpa sadar; klaim keamanan tanpa bukti |
| Penyerang perangkat root/terkompromi | Membaca sandbox aplikasi dan memori | Mengekstrak catatan SQLite atau API key dari memori |

## 4. Aliran data dan batas kepercayaan

```text
[Pengguna]
   |
   | (1) ketik catatan / pertanyaan / API key
   v
[UI Flutter] --(2) baca/tulis--> [SharedPreferences]  (tema, lastOpened)
   |         --(3) baca/tulis--> [SQLite notes]       (judul, isi, status)
   |         --(4) simpan/baca-> [flutter_secure_storage / Android Keystore]
   |                                (API key AI)
   |
   | (5) HTTPS + header x-goog-api-key
   +-------------------------------> [Google Gemini API]   (batas trust: pihak ketiga)
   |
   | (6) HTTPS (data demo)
   +-------------------------------> [JSONPlaceholder]     (batas trust: pihak ketiga)
   |
   | (7) event/error terbatas
   +-------------------------------> [Monitoring lokal / Firebase bila dikonfigurasi]

[Build lokal/CI] --(8) APK/AAB + build/symbols --> [Artefak rilis]
```

Batas kepercayaan utama:

1. **Perangkat pengguna vs aplikasi**: sandbox Android dan Keystore melindungi
   data lokal selama perangkat tidak dikompromikan.
2. **Aplikasi vs internet**: semua panggilan memakai HTTPS; aplikasi hanya
   memercayai CA sistem dan menolak cleartext.
3. **Aplikasi vs layanan pihak ketiga**: pertanyaan AI dan API key dikirim ke
   Google Gemini. Tidak ada backend perantara, jadi API key adalah kunci
   milik pengguna (BYOK) yang berada di sisi klien.
4. **Repo/CI vs artefak**: debug symbols dan artefak build tidak di-commit;
   workflow hanya membaca kode (`contents: read`).

## 5. Daftar ancaman dan kontrol

Skala: **L** (kemungkinan) 1-5, **I** (dampak) 1-5, skor = L x I.
Kategori: 1-4 Rendah, 5-9 Sedang, 10-16 Tinggi, 20-25 Kritis.
Kolom "Awal" adalah perkiraan sebelum hardening Week 15; kolom "Residual"
adalah kondisi setelah perubahan yang benar-benar ada di kode.

| ID | Ancaman (STRIDE ringkas) | Aset | Kontrol yang ada setelah Week 15 | Awal (L x I) | Residual (L x I) | Status |
|---|---|---|---|---|---|---|
| T-01 | API key terlihat di layar Pengaturan karena field di-prefill dari secure storage dan tidak disamarkan (Information Disclosure) | A-01 | Field kosong, `obscureText: true`, saran/autocorrect mati, status hanya "tersimpan (disamarkan)", input langsung dibersihkan setelah disimpan, tidak ada tampilan ulang nilai key (`settings_page.dart`) | 4 x 4 = 16 (Tinggi) | 1 x 4 = 4 (Rendah) | Dimitigasi (SEC-001) |
| T-02 | API key bocor lewat URL `?key=` yang tercatat di log proxy, riwayat jaringan, atau pesan error (Information Disclosure) | A-01 | Key dikirim lewat header `x-goog-api-key`; URL tanpa query key; logging header/body/error dimatikan; error ke UI digeneralisasi (`ai_repository_impl.dart`, `api_client.dart`) | 4 x 4 = 16 (Tinggi) | 1 x 4 = 4 (Rendah) | Dimitigasi (SEC-002, SEC-003, SEC-005) |
| T-03 | Catatan, preferensi, atau data aplikasi ikut backup perangkat dan bisa diambil (Information Disclosure) | A-02, A-04, A-09 | `android:allowBackup="false"` di manifest; data catatan tetap di sandbox aplikasi | 2 x 4 = 8 (Sedang) | 1 x 4 = 4 (Rendah) | Dimitigasi (SEC-006) |
| T-04 | Pesan exception mentah memuat detail respons, path, atau data permintaan lalu tampil di UI/log (Information Disclosure) | A-01, A-03, A-05 | Catch-all mengembalikan pesan generik; kegagalan baca secure storage memakai `LocalFailure` generik; `_friendlyDioMessage` hanya memetakan tipe error; log lokal hanya `runtimeType` | 3 x 3 = 9 (Sedang) | 1 x 2 = 2 (Rendah) | Dimitigasi (SEC-003, SEC-005) |
| T-05 | Log jaringan/debug di build release mencetak header, body, atau error sensitif (Information Disclosure) | A-01, A-03, A-05 | `LogInterceptor` hanya dipasang bila `kDebugMode`/opsi eksplisit, dengan `requestHeader`, `requestBody`, `responseHeader`, `responseBody`, dan `error` semuanya `false`; `_log` dan benchmark `debugPrint` hanya saat debug | 4 x 4 = 16 (Tinggi) | 1 x 3 = 3 (Rendah) | Dimitigasi (SEC-005) |
| T-06 | Serangan MITM atau cleartext saat aplikasi menghubungi layanan (Spoofing/Tampering) | A-01, A-03 | `usesCleartextTraffic="false"`, `network_security_config` menolak cleartext dan hanya memercayai CA sistem; semua endpoint HTTPS. Certificate pinning tidak dipakai (risiko diterima, R-02) | 2 x 4 = 8 (Sedang) | 2 x 3 = 6 (Sedang) | Sebagian, risiko diterima (R-02) |
| T-07 | Advertising ID terbaca/terpakai lewat izin transitif Firebase (Information Disclosure) | A-04, A-07 | `com.google.android.gms.permission.AD_ID` dibuang dengan `tools:node="remove"`; tidak ada iklan di aplikasi; manifest release sudah diverifikasi. Izin `ACCESS_ADSERVICES_*` lain masih ada (R-06) | 4 x 2 = 8 (Sedang) | 1 x 2 = 2 (Rendah) | Dimitigasi (SEC-006), sisa izin diterima (R-06) |
| T-08 | Reverse engineering APK/AAB membuka nama kelas/fungsi atau detail implementasi (Information Disclosure) | A-01, A-06, A-08 | Build release memakai `--obfuscate --split-debug-info=build/symbols`; API key tidak ada di kode; symbols tidak di-commit. Peringatan ELF DWARF masih muncul (R-07) | 3 x 4 = 12 (Tinggi) | 2 x 3 = 6 (Sedang) | Sebagian, risiko diterima (R-07) |
| T-09 | Pertanyaan pengguna dikirim ke Google Gemini; prompt berisi data pribadi atau upaya prompt injection (Information Disclosure/Tampering) | A-03 | System prompt melarang memberi data pribadi/rahasia dan membatasi jawaban; tidak ada penyimpanan riwayat chat ke disk; tidak ada backend perantara. Tidak ada consent/privacy notice di aplikasi (R-09) | 3 x 3 = 9 (Sedang) | 3 x 3 = 9 (Sedang) | Risiko diterima (R-09) |
| T-10 | Perangkat root/terkompromi membaca database SQLite catatan (Information Disclosure) | A-02 | Aplikasi tidak memakai SQLCipher; mengandalkan sandbox Android dan `allowBackup="false"` (R-03) | 2 x 4 = 8 (Sedang) | 2 x 4 = 8 (Sedang) | Risiko diterima (R-03) |
| T-11 | Dependensi usang atau rentan memasukkan kode berbahaya (Tampering/Supply Chain) | A-06, A-08 | `pubspec.lock` di-commit; dependensi langsung dicek dengan `flutter pub outdated`; tidak ada scanner CVE otomatis; 4 dependensi langsung tertinggal (R-08) | 3 x 4 = 12 (Tinggi) | 3 x 3 = 9 (Sedang) | Risiko diterima (R-08) |
| T-12 | APK/AAB rilis ditandatangani debug keystore sehingga integritas/identitas rilis lemah (Spoofing/Tampering) | A-06, A-08 | Masih memakai debug signing key untuk kebutuhan praktikum; keystore produksi belum ada (R-01) | 2 x 4 = 8 (Sedang) | 2 x 4 = 8 (Sedang) | Risiko diterima (R-01) |
| T-13 | Izin transitif Firebase (`ACCESS_ADSERVICES_ATTRIBUTION`, `ACCESS_ADSERVICES_AD_ID`, install-referrer, dynamic receiver) tetap muncul di manifest gabungan (Information Disclosure) | A-07 | Izin `AD_ID` sudah dibuang; izin lain berasal dari manifest library dan tidak dipakai kode aplikasi; Firebase belum dikonfigurasi (R-06) | 3 x 2 = 6 (Sedang) | 2 x 2 = 4 (Rendah) | Risiko diterima (R-06) |

## 6. Asumsi dan keterbatasan

- Penilaian ini dilakukan dengan membaca kode, diff, test, manifest release
  gabungan, dan log build di mesin lokal. Tidak ada perangkat/emulator Android
  yang terhubung (`adb devices` kosong), jadi tidak ada bukti runtime
  `run-as`, `logcat`, instalasi APK, atau percobaan backup di perangkat nyata.
- Test `SecureApiKeyStore` memakai `FlutterSecureStorage.setMockInitialValues`,
  bukan instrumentasi Android Keystore. Perilaku penyimpanan nyata mengikuti
  implementasi plugin `flutter_secure_storage 11.2.0`.
- Verifikasi Android release lokal memakai Flutter 3.50.3 + Temurin 21;
  format/analyze/test/web memakai Flutter 3.47.2. Workflow CI memakai channel
  `stable` dan belum dijalankan untuk commit Week 15 sampai saya push.
- Tidak ada akun Play Console/Firebase, jadi unggahan AAB, uji Internal
  testing, dan verifikasi telemetri Firebase tidak dilakukan.
- Tidak ada scanner SAST/DAST/CVE otomatis. `flutter pub outdated` hanya
  menunjukkan versi lebih baru, bukan kerentanan.
- Skor risiko adalah judgement saya untuk konteks praktikum, bukan penilaian
  resmi. Risiko residual yang saya terima tercatat eksplisit di
  [`risk-register.md`](risk-register.md).

## 7. Pemicu tinjauan ulang

Threat model ini perlu ditinjau ulang bila:

- ada backend perantara atau perubahan cara API key dikelola;
- data pengguna bertambah sensitif (misalnya data akademik nyata) atau ada
  fitur akun/login;
- Firebase/Play Console mulai dikonfigurasi dan telemetri benar-benar aktif;
- dependensi utama (Dio, `flutter_secure_storage`, Firebase, SQLite) naik versi
  mayor atau ada advisory keamanan;
- perangkat/emulator Android tersedia untuk verifikasi runtime;
- aplikasi akan didistribusikan ke publik atau diunggah ke Play Store.
