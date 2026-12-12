# Minggu 9 — AI-assisted Development (Vibe Coding)

Saya tambah satu fitur kecil ke project Minggu 7-8 (`week7_notes_clean` → `week9_notes_search`): **pencarian judul/isi catatan** dengan empty state, dikerjai lewat workflow AI-assisted development (generate → verify → test → refactor → explain).

**M.Adhitya Yusuf Al-Ayyubi · NIM 244107020045 · TI-2H**

## Apa yang dikerjakan

- Prompt 5 slot (peran, konteks, tugas, batas, output) disimpan di `docs/ai-challenge.md`.
- AI menghasilkan draf awal: logika filter masih menempel di widget (`search_filter.dart`), case-sensitive, tanpa trim.
- Saya verifikasi lewat test merah: query `BELANJA` gagal, query `flutter` dengan spasi gagal, query `senin` gagal.
- Refactor: aturan filter dipindah ke `features/notes/domain/usecases/search_notes.dart` (murni Dart), state query di `SearchQueryNotifier`, hasil ditampilkan via `filteredNotesProvider`, empty state terpisah di `SearchEmptyState`.
- 25 test lulus (19 lama + 6 baru), `flutter analyze` bersih, `dart format` 0 changed.

## Hasil verifikasi AI saya

| Keputusan | Penjelasan singkat |
|---|---|
| `search_filter.dart` draf awal | Dihapus — logika filter di presentation melanggar Dependency Rule; uji gagal case/trim. |
| `SearchNotes` di domain | Diterima — murni Dart (0 import Flutter/SQLite/Dio), 5 unit test lulus. |
| `SearchEmptyState` widget | Diterima — beda dari "belum ada catatan", tombol reset, query ditampilkan. |
| `SearchQueryNotifier` + `filteredNotesProvider` | Diterima — state di presentation, notifier v3 (bukan `StateProvider` lama). |
| Usulan `StateProvider<String>` dari AI | Ditolak — sudah dihapus di Riverpod 3, kompilasi gagal. |
| Usulan filter lewat SQLite `LIKE` | Ditolak — query disk setiap ketikan tanpa debounce lebih lambat dari in-memory. |

## Tabel peta folder

```text
09-week-9-ai-assisted-development/
├── week9_notes_search/      # Project Flutter yang dapat dijalankan (di-ignore Git)
│   ├── lib/                 # layer data/domain/presentation (final)
│   └── test/                # 25 test (search_filter_test + search_notes_widget_test + lama)
├── lib/                     # Salinan kode final untuk portofolio
├── test/                    # Salinan test final untuk portofolio
├── docs/
│   └── ai-challenge.md      # Prompt, output AI, verifikasi, keputusan, refleksi
├── screenshots/             # 01..05
└── README.md
```

> Yang bisa dijalankan ada di `week9_notes_search/` (di-ignore). `lib/` dan `test/` adalah salinan final untuk portofolio.

## Bukti uji

Draf awal AI gagal pada 3 uji (case-insensitive, trim, pencarian di body). Setelah dipindah ke domain + diformat ulang, semua hijau:

```bash
cd week9_notes_search
flutter pub get
flutter analyze
dart format --set-exit-if-changed lib test
flutter test
```

```text
Analyzing week9_notes_search...
No issues found! (ran in 41.2s)
Formatted 34 files (0 changed) in 0.08 seconds.
00:07 +25: All tests passed!
```

**Output analyze.**
![flutter analyze](screenshots/05-machines.png)

**Output test.**
![flutter test](screenshots/05-machines.png)

**Bukti dependency rule (tiga grep, 0 hasil).**
![Bukti grep sterilitas](screenshots/04-grep.png)

**Screenshot aplikasi (mobile viewport 390×844).**

Pencarian kosong — semua catatan ditampilkan.
![Daftar catatan + pencarian](screenshots/01-search-list.png)

Query "catatan 3" — satu hasil.
![Pencarian cocok](screenshots/02-search-match.png)

Query tak cocok — empty state.
![Empty state pencarian](screenshots/03-search-empty.png)

## Menjalankan

```bash
cd 09-week-9-ai-assisted-development/week9_notes_search
flutter pub get
flutter analyze
dart format --set-exit-if-changed lib test
flutter test
flutter run -d chrome   # buka http://localhost:...?demo=notes
```

Demo deterministik (hanya web): `?demo=search-match` dan `?demo=search-empty`.

Membuat ulang screenshot:

```bash
flutter build web --release
python screenshots/take_screenshots.py
```

## Refleksi

**Satu halusinasi AI yang saya temukan dan buktikan:** AI menghasilkan `StateProvider<String>((ref) => '')`. Di Riverpod 3.4.3 yang saya pakai, `StateProvider` sudah dipindah ke `legacy.dart` dan tidak diekspor standar — kompilasi gagal. Dibuktikan lewat `flutter analyze` gagal + mencoba `grep "class StateProvider"` di paket `riverpod-3.4.3` (0 hasil). Saya ganti dengan `SearchQueryNotifier extends Notifier<String>`.

**Prompt yang paling membantu:** yang sudah dipersempit dengan batasan arsitektur ("presentation → domain ← data", domain murni Dart, fungsi < 40 baris). Prompt kabur ("buatkan search yang keren") menghasilkan logika di widget yang sulit diuji.

**Satu refactor yang saya lakukan:** memindahkan aturan filter dari `notes_page.dart` ke `SearchNotes` di domain, mengekstrak `SearchEmptyState`, dan memindahkan state query ke `SearchQueryNotifier`. Halaman utama menyusut banyak baris dan aturan bisnis bisa diuji tanpa Flutter.

**Keputusan terima/tolak yang paling sulit:** menolak usulan AI untuk filtering via SQLite `LIKE %query%` pada setiap ketikan. Secara arsitektural terdengar native, tapi tanpa debounce akan menimbulkan disk churn dan frame drop di aplikasi catatan offline lokal. In-memory filtering pada data yang sudah dimuat jauh lebih halus.

Detail lengkap (prompt mentah, output awal AI, dan catatan tiap keputusan): [`docs/ai-challenge.md`](docs/ai-challenge.md).
