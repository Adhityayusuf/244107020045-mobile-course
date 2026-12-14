# Minggu 12 — Testing & Quality Assurance

Saya lanjutkan project Week 11 (`week11_perf` → `week12_testing`) dan
fokus pada pengujian yang lebih lengkap: menambahkan tiga skenario alur
utama setara integration test, menjalankan coverage, lalu mendokumentasikan
hasilnya.

**M.Adhitya Yusuf Al-Ayyubi · NIM 244107020045 · TI-2H**

## Peta folder

```text
12-week-12-testing-quality-assurance/
├── week12_testing/            # Project Flutter yang dapat dijalankan
│   ├── lib/                   # Kode aplikasi (sama seperti Week 11)
│   ├── test/                  # 42 test: unit, widget, alur utama
│   │   ├── integration_flow_test.dart  # S1–S3 alur utama (baru Week 12)
│   │   ├── search_notes_widget_test.dart
│   │   ├── widget_test.dart
│   │   ├── performance_test.dart
│   │   ├── get_notes_test.dart
│   │   ├── ask_ai_test.dart
│   │   ├── ai_chat_notifier_test.dart
│   │   ├── note_test.dart
│   │   ├── search_filter_test.dart
│   │   └── fakes.dart
│   └── integration_test/
│       └── app_test.dart      # Versi integration_test penuh (lihat Kendala)
├── lib/                       # Salinan kode final untuk portofolio
├── test/                      # Salinan test final untuk portofolio
├── screenshots/
└── README.md
```

> Yang bisa dijalankan ada di `week12_testing/`. Folder ini baru ikut
> ter-track di Git sejak Week 13 agar workflow CI bisa menjalankannya.

## Skenario pengujian

### Unit test

| File | Skenario | Hasil |
|---|---|---|
| `note_test.dart` | Entity `Note` bisa dibuat, `dirty` default false | ✅ |
| `get_notes_test.dart` | `GetNotes` meneruskan daftar dari repo; `AddNote` tolak judul kosong; `SyncNotes` tandai bersih dan laporkan jumlah | ✅ |
| `search_filter_test.dart` | `SearchNotes` cocokkan judul/isi, case-insensitive, kosong kembalikan semua | ✅ |
| `ask_ai_test.dart` | `AskAi` tolak pertanyaan kosong tanpa panggil repo; propagasi failure | ✅ |
| `ai_chat_notifier_test.dart` | `AiChatNotifier` tambah pesan user+assistant, clearChat kosongkan riwayat | ✅ |

### Widget test

| File | Skenario | Hasil |
|---|---|---|
| `widget_test.dart` | `NoteTile` tampilkan badge "Belum tersinkron" saat dirty; `NoteDetailPage` format waktu lewat `formatNoteTime` | ✅ |
| `search_notes_widget_test.dart` | Kolom cari tampil di atas daftar; ketikan menyaring daftar; query tanpa hasil tampilkan empty state + bisa reset | ✅ |
| `performance_test.dart` | `RepaintBoundary` di `NoteTile`; lazy loading 200 tile; toggle offline tidak rebuild tile; benchmark 1000 catatan < 100 ms | ✅ |

### Alur utama (setara integration test)

Ditulis di `test/integration_flow_test.dart` menggunakan `ProviderScope` +
`MaterialApp` biasa, dengan `_StoringFakeRepo` yang menyimpan perubahan di
memori selama test berlangsung.

| Skenario | Yang diuji | Hasil |
|---|---|---|
| S1 – Tambah catatan | `notesProvider.notifier.add()` menyimpan ke repo, memanggil `refresh()`, daftar di UI langsung menampilkan catatan baru | ✅ |
| S2 – Cari catatan | Kolom cari menyaring daftar real-time, tombol reset mengembalikan semua catatan | ✅ |
| S3 – Detail catatan | `NoteDetailPage` menampilkan judul, isi, dan waktu terformat (bukan `toString()` mentah) saat data dikirim sebagai `initial` | ✅ |

### Kendala integration_test runner

`integration_test/app_test.dart` sudah ditulis dengan skenario yang sama
persis, namun tidak bisa dijalankan di mesin ini:

- `-d windows` butuh Visual Studio Build Tools yang belum terinstal
  (kendala yang sama sejak Week 1, sudah didokumentasikan di README Week 1).
- `-d chrome` belum didukung `flutter test` dengan runner `integration_test`
  pada Flutter 3.47.

Ketiga skenario dijalankan via `flutter_test` di
`test/integration_flow_test.dart` sebagai gantinya.

## Hasil pengujian dan coverage

```text
dart format --set-exit-if-changed lib test
→ Formatted 48 files (1 changed) in 0.16 seconds.

flutter analyze
→ No issues found!

flutter test --coverage
→ 00:18 +42: All tests passed!
```

**Coverage keseluruhan: 49,2%** (289 dari 587 baris tereksekusi).

Rincian per area:

| Area | Keterangan |
|---|---|
| Domain (entity, use case) | Tinggi — semua path utama diuji unit test |
| Presentation (NoteTile, NoteDetailPage, NotesPage) | Sedang — widget test dan alur utama menjangkau path utama |
| Data (SQLite impl, Dio) | Rendah — implementasi nyata tidak dijalankan di test; semua test pakai fake/stub |
| Halaman performa / AI chat | Parsial — diuji lewat widget test, tidak lewat integration runner |

Coverage 49,2% wajar untuk project dengan lapisan data SQLite dan Dio yang
tidak berjalan di lingkungan test unit/widget — bagian itu memang sengaja
digantikan oleh fake repository.

**Output tiga mesin hijau (format + analyze + test).**
![Tiga mesin hijau](screenshots/03-machines.png)

**Screenshot aplikasi (mobile viewport 390×844).**

Daftar catatan.
![Daftar catatan](screenshots/01-notes-list.png)

Halaman obrolan AI.
![AI chat](screenshots/02-ai-chat.png)

## Peran fake repository

`_StoringFakeRepo` di `integration_flow_test.dart` (dan `FakeNoteRepository`
di test-test lain) menggantikan SQLite sehingga test bisa berjalan tanpa
database asli, deterministik, dan cepat.

Tanpa fake, `addNote()` akan menulis ke SQLite sungguhan yang sulit diatur
kondisi awalnya di setiap test. Dengan fake, saya bisa mulai dari state yang
persis sama di tiap test dan memverifikasi perubahan state secara terisolasi.

## Perbedaan widget test dan integration test

| | Widget test | Integration test |
|---|---|---|
| Environment | Flutter test runner (VM/headless) | Device atau emulator nyata |
| Database/platform channel | Harus diganti fake | Berjalan asli |
| Kecepatan | Cepat (< 20 detik) | Lambat (menit) |
| Navigasi lintas halaman | Butuh `GoRouter` atau `MaterialApp.router` di harness — terkadang konflik | Langsung di app nyata |
| Cocok untuk | Logika, widget tunggal, alur dalam satu halaman | Alur lintas halaman, animasi, platform channel |

## Refleksi

**Bug apa yang terdeteksi lewat test?**
Test S1 pertama kali gagal karena `GoRouter` di dalam widget test meninggalkan
state kotor saat teardown — semua test berikutnya crash dengan assertion
`_dependents.isEmpty`. Saya ganti harness ke `MaterialApp` biasa dan
memanggil `add()` langsung via `ProviderScope.containerOf`, yang justru
menguji provider chain lebih murni (use case → repo → refresh → rebuild)
tanpa routing sebagai perantara.

**Nilai fake repository dalam pengujian?**
Fake memutus ketergantungan test dari SQLite dan jaringan. Test yang awalnya
hanya bisa jalan di perangkat Android bisa dijalankan di mana saja, kapan
saja, tanpa setup khusus. Hasilnya juga deterministik — state awal data
selalu sama.

**Kapan pakai widget test vs integration test?**
Widget test cukup untuk menguji logika UI, interaksi dalam satu halaman, dan
verifikasi tampilan widget. Integration test baru diperlukan saat alur
melintasi beberapa halaman, melibatkan platform channel (kamera, notifikasi),
atau membutuhkan verifikasi animasi yang tidak bisa disimulasikan di harness.

## Menjalankan

```bash
cd 12-week-12-testing-quality-assurance/week12_testing
flutter pub get
flutter test
flutter test --coverage
flutter run -d chrome
```
