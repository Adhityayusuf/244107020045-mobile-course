# Risk Register - Week 15 Secure Mobile Development

| Item | Nilai |
|---|---|
| Aplikasi | `week12_testing` versi `1.0.1+4` |
| Tanggal | 17 Desember 2026 |
| Penyusun | M.Adhitya Yusuf Al-Ayyubi (NIM 244107020045, TI-2H) |
| Status | Risiko residual setelah hardening Week 15 |
| Skala | L (1-5) x I (1-5); Rendah 1-4, Sedang 5-9, Tinggi 10-16, Kritis 20-25 |

Dokumen ini mencatat risiko yang **sengaja saya terima** untuk lingkup
praktikum, lengkap dengan alasan, kontrol kompensasi, dan pemicu tinjauan
ulang. Menerima risiko di sini bukan berarti mengabaikannya: setiap baris
punya tindak lanjut yang jelas sebelum aplikasi dipakai lebih luas.

| ID | Risiko residual | Skor | Status | Mengapa diterima sekarang | Kontrol kompensasi | Tindak lanjut dan pemicu tinjauan |
|---|---|---|---|---|---|---|
| R-01 | APK/AAB release ditandatangani debug keystore, bukan kunci rilis produksi | L2 x I4 = 8 (Sedang) | **Diterima** | Belum ada keystore produksi/Play Console; artefak hanya untuk praktikum dan bukti build, tidak diunggah ke Play Store | Artefak tidak di-commit; `.gitignore` menolak `*.jks`, `*.keystore`, `key.properties`; tidak ada kredensial signing di repo | Buat upload keystore di luar repo + `key.properties` lokal sebelum distribusi publik; gunakan Play App Signing; tinjau ulang sebelum unggah pertama ke Play Console |
| R-02 | Tidak ada certificate pinning ke Google Gemini/JSONPlaceholder | L2 x I3 = 6 (Sedang) | **Diterima** | Pinning sertifikat Google berisiko gagal saat rotasi; JSONPlaceholder hanya data demo. Mengandalkan HTTPS + CA sistem lebih andal untuk lingkup ini | `usesCleartextTraffic="false"`, `network_security_config` hanya trust anchor `system`, semua endpoint HTTPS, API key di header | Tinjau ulang bila ada backend sendiri, data sensitif produksi, atau kebutuhan kepatuhan; pertimbangkan pinning CA/leaf dengan rencana rotasi |
| R-03 | Database SQLite catatan tidak dienkripsi di level aplikasi | L2 x I4 = 8 (Sedang) | **Diterima** | Catatan adalah data praktikum; menambah SQLCipher berarti dependensi native + migrasi database di luar hardening minimal Week 15 | Data di sandbox Android; `allowBackup="false"`; tidak ada ekspor/sharing catatan; akses jaringan hanya untuk fitur AI/REST demo | Evaluasi SQLCipher bila catatan berisi data pribadi nyata atau regulasi mewajibkan enkripsi at-rest; tinjau ulang sebelum rilis publik |
| R-04 | API key Gemini dipegang klien (BYOK) tanpa backend perantara | L2 x I4 = 8 (Sedang) | **Diterima** | Tidak ada server/backend di lingkup praktikum; key adalah milik pengguna yang diketik sendiri di Pengaturan | Secure storage + Keystore, UI disamarkan dan tidak menampilkan ulang, dikirim via header bukan query, error diredaksi, log debug-only, release di-obfuscate | Pindahkan ke backend/proxy bila aplikasi produksi; batasi API key di Google Cloud (API restriction, kuota); tinjau ulang saat ada backend atau multi-pengguna |
| R-05 | Tidak ada bukti/verifikasi runtime di perangkat Android nyata | L3 x I3 = 9 (Sedang) | **Diterima (keterbatasan lingkungan)** | Tidak ada perangkat Android, emulator, atau AVD; `adb devices` kosong. Saya tidak boleh mengarang bukti runtime | 53 test unit/widget, analyze `--fatal-infos`, scan statis, manifest release gabungan, build APK/AAB nyata, screenshot web Chrome 390x844 | Jalankan instrumentation test/Keystore nyata, `logcat`, `run-as`, dan uji instalasi saat perangkat/AVD tersedia; tinjau ulang sebelum rilis publik |
| R-06 | Izin transitif Firebase (`ACCESS_ADSERVICES_ATTRIBUTION`, `ACCESS_ADSERVICES_AD_ID`, `BIND_GET_INSTALL_REFERRER_SERVICE`, dynamic receiver) masih ada di manifest gabungan | L2 x I2 = 4 (Rendah) | **Diterima** | Berasal dari manifest library `firebase_analytics`/Firebase; kode aplikasi tidak memakai iklan/atribusi dan Firebase belum dikonfigurasi | `com.google.android.gms.permission.AD_ID` sudah dibuang dengan `tools:node="remove"` dan diverifikasi di manifest release; tidak ada izin lokasi/kontak/kamera/mikrofon | Cek ulang manifest tiap update dependensi Firebase; siapkan `tools:node="remove"` tambahan bila izin tersebut tidak diperlukan dan aman; tinjau sebelum privacy review Play Store |
| R-07 | Build release masih memunculkan peringatan ELF DWARF; flag `--strip` belum diuji | L2 x I3 = 6 (Sedang) | **Diterima sementara** | Build Flutter 3.50.3 sudah memakai `--obfuscate --split-debug-info=build/symbols`, tetapi memperingatkan generated ELF berisi unobfuscated DWARF dan menyarankan `--strip`; flag itu belum ada di `flutter build apk --help` yang saya cek | Debug symbols dipisah ke `build/symbols/` (tidak di-commit, artefak CI retention 7 hari); API key tidak ada di binary; symbols tidak disertakan ke APK/AAB | Uji `--strip`/opsi strip yang didukung Flutter saat tersedia, periksa isi ELF/APK dengan tool yang sesuai, dan tinjau ulang sebelum distribusi publik |
| R-08 | Dependensi usang dan tidak ada scanner kerentanan otomatis | L3 x I3 = 9 (Sedang) | **Diterima** | Fokus Week 15 adalah hardening minimal aplikasi; menaikkan semua dependensi sekaligus berisiko merusak 42 test lama dan build Flutter 3.50.3. `flutter pub outdated` hanya pembanding versi, bukan audit CVE | `pubspec.lock` di-commit; CI memakai `contents: read`; tidak menambah dependensi baru untuk hardening; empat dependensi langsung yang tertinggal sudah dicatat | Jalankan audit dependensi (mis. `dart pub outdated` + scanner advisory) sebelum rilis; naikkan bertahap dengan test/CI; tinjau bulanan atau saat ada advisory keamanan |
| R-09 | Pertanyaan AI diproses pihak ketiga dan belum ada privacy notice/consent formal | L3 x I3 = 9 (Sedang) | **Diterima** | Fitur AI memang memanggil Google Gemini; aplikasi praktikum belum punya backend/legal review. Data minimization sudah diterapkan tetapi bukan kepatuhan penuh UU PDP | Tidak ada penyimpanan riwayat chat ke disk oleh aplikasi; system prompt melarang membagikan data pribadi/rahasia; hanya `screen_name=settings` untuk event analytics; Firebase belum aktif | Tambahkan privacy notice/consent, jelaskan pengiriman pertanyaan ke Google Gemini, retensi, dan hak pengguna sebelum rilis publik; jangan gunakan data pribadi nyata untuk uji; tinjau ulang saat ada fitur akun/backend |
| R-10 | Telemetri Firebase/Crashlytics dan distribusi Play Console belum terhubung | L2 x I3 = 6 (Sedang) | **Diterima (keterbatasan lingkungan)** | Proyek Firebase dan akun Play Console belum tersedia sejak Week 14; kandidat rilis ditahan dari distribusi | `Monitoring.init()` aman gagal dan mencatat log lokal berisi `jenis: runtimeType` (maks. 50); status ditampilkan jujur di Pengaturan; tidak ada klaim unggahan/telemetri | Setelah akun tersedia: `flutterfire configure`, uji crash di dashboard, unggah AAB ke Internal testing; tinjau ulang sebelum distribusi |
| R-11 | File log/screenshot lokal dan artefak CI bisa memuat informasi internal | L1 x I2 = 2 (Rendah) | **Diterima** | Log verifikasi dan skrip screenshot memang dibuat lokal untuk bukti pengerjaan; tidak di-commit | `.gitignore` mengecualikan `*_output.txt`, `screenshots/*.py`, build, keystore, `key.properties`, `.env*`; scan rahasia `lib/` 0 temuan; screenshot hanya memakai key dummy; artefak CI retention 7 hari | Tetap periksa `git status` sebelum commit; jangan pernah menaruh key asli di screenshot/log; tinjau aturan ignore bila menambah jenis artefak baru |

## Ringkasan keputusan

- **Risiko tinggi yang berhasil diturunkan:** paparan API key di UI/URL/log,
  logging data sensitif di release, dan backup/AD_ID sudah ditutup atau
  dikurangi dengan bukti (test, manifest, build).
- **Risiko sedang yang diterima secara sadar:** tanpa pinning, SQLite tanpa
  enkripsi aplikasi, BYOK tanpa backend, debug signing, ELF DWARF, dependensi
  usang, dan belum ada privacy notice formal.
- **Keterbatasan lingkungan, bukan keputusan desain:** tidak ada perangkat
  Android/emulator, Firebase/Play Console, dan run CI Week 15 belum terjadi
  sampai push dilakukan.

## Ritme tinjauan

- Tinjau ulang sebelum setiap rilis/penyerahan, saat dependensi utama naik
  versi, saat ada advisory keamanan, atau saat perangkat uji Android tersedia.
- Perbarui skor dan status di sini bila kontrol baru ditambahkan; jangan
  menghapus baris risiko tanpa mencatat bukti penutupannya.
