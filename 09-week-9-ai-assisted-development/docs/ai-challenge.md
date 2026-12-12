# AI Challenge - Week 9

Catatan **AI Challenge** saya di praktikum AI-assisted Development / Vibe Coding:
prompt yang saya kasih, jawaban awal AI, yang saya verifikasi, yang saya perbaiki,
keputusan final, dan bukti testing.

Nama: M.Adhitya Yusuf Al-Ayyubi (NIM 244107020045, Kelas TI-2H)

## 1. Prompt yang saya pakai

Promptnya saya susun dengan formula 5 slot (peran, konteks, tugas, batas, output)
dari modul:

```
Peran: Senior Flutter Developer dengan spesialisasi Clean Architecture.
Konteks: Proyek Flutter feature-first (presentation -> domain <- data),
Riverpod 3.x, SQLite (sqflite), Dio. Basis kode ada di
week7_notes_clean lib/features/notes/{domain,data,presentation}.
Tugas: Tambah fitur pencarian judul + isi catatan dengan empty state ketika
query tidak menghasilkan catatan.
Batas: Jangan melanggar Dependency Rule (domain murni Dart, tanpa
Flutter/SQLite/Dio). Fungsi maksimal 40 baris. Gunakan Riverpod Notifier
resmi v3, bukan StateProvider lama. Sertakan empty state dan 1 widget test.
Output: Kode use case, notifier/provider, widget empty state, unit test, dan
widget test pembuktian.
```

Saya tidak menempelkan seluruh repo (500+ file) ke AI — hanya struktur folder,
kontrak `Note` entity, dan versi dependensi dari `pubspec.yaml`. Tidak ada
token atau secret yang saya sertakan.

## 2. Output awal AI (draf yang saya terima)

AI menghasilkan file `lib/features/notes/presentation/search_filter.dart`:

```dart
import '../../domain/entities/note.dart';

List<Note> filterNotes(List<Note> notes, String query) {
  if (query.isEmpty) return notes;
  return notes
      .where((n) => n.title.contains(query) || n.body.contains(query))
      .toList();
}
```

Masalah yang saya temukan dari draf ini (dibuktikan lewat test):

1. `n.title.contains(query)` — case-sensitive, jadi query `BELANJA` tidak
   nemukan catatan berjudul "Belanja".
2. Tidak di-trim — query `  flutter  ` gagal meski ada catatan "Belajar Flutter".
3. Logika filter masih di presentation, bukan domain — melanggar Dependency Rule
   Minggu 7 dan sulit diuji tanpa widget.

## 3. Verifikasi saya (6 langkah)

1. **Baca tiap baris** — tandai yang belum dipahami (path import salah di draf: `../../domain/entities/note.dart`, seharusnya `../domain/entities/note.dart`).
2. **Cek import** — domain bebas Flutter/Dio/SQLite (grep: 0 hasil).
3. **Cek API** — `Riverpod Notifier v3` ada; `StateProvider` sudah dihapus di
   Riverpod 3.4.3 (grep `class StateProvider` di paket `riverpod-3.4.3`: 0 hasil).
4. **`flutter analyze`** — nol issue.
5. **Tulis test** — 1 test sukses + 1+ test gagal untuk search.
6. **Uji manual** — query kosong, cocok, dan tak cocok (empty state).

## 4. Yang saya perbaiki (refactor)

- Pindah aturan filter ke `features/notes/domain/usecases/search_notes.dart` (`SearchNotes`, murni Dart).
- Ekstrak widget `SearchEmptyState` (beda dari "belum ada catatan").
- State query dipindah ke `SearchQueryNotifier extends Notifier<String>` + `searchQueryProvider`.
- Hasil filter diekspose lewat `filteredNotesProvider`; widget hanya menampilkan.
- Menghapus `search_filter.dart` draf lama dari presentation.

## 5. Tabel usulan AI vs keputusan saya

| # | Usulan AI | Level | Keputusan | Alasan teknis & bukti |
|---|---|---|---|---|
| 1 | Logika filter di dalam widget Presentation | Blocker | Ditolak + ditulis ulang di domain | Melanggar Dependency Rule; uji gagal case/trim. Dibuktikan `search_filter_test.dart` (3 test gagal sebelum, 5 lulus sesudah). |
| 2 | `StateProvider<String>` untuk state query | Blocker | Ditolak | Riverpod 3.4.3 sudah hapus `StateProvider`; kompilasi gagal. Ganti `SearchQueryNotifier extends Notifier<String>`. |
| 3 | Filter via SQLite `LIKE %query%` | Saran | Ditolak | Tanpa debounce, query disk setiap ketikan lebih lambat dari in-memory filtering pada data lokal yang sudah dimuat. |

## 6. Bukti akhir

- `flutter analyze`: No issues found (`analyze_output.txt`).
- `dart format --set-exit-if-changed lib test`: 0 changed (`format_output.txt`).
- `flutter test`: 25 test lulus (`test_output.txt`).
- Tiga grep sterilitas: 0 hasil masing-masing (`grep_output.txt`).

Screenshot bukti ada di `screenshots/04-grep.png` dan `screenshots/05-machines.png`.

## 7. Refleksi saya

**Halusinasi AI apa yang saya temukan dan bagaimana saya membuktikannya?**
AI menghasilkan `StateProvider<String>((ref) => '')`. Di Riverpod versi 3 yang
saya pakai, `StateProvider` sudah dihapus/dipindah ke legacy — kompilasi gagal.
Saya membuktikannya dengan `flutter analyze` + mencoba `grep` di paket
`riverpod-3.4.3` (0 hasil `class StateProvider`). Saya ganti dengan
`SearchQueryNotifier extends Notifier<String>`.

**Prompt mana yang paling membantu dan apa yang saya ubah?**
Prompt yang sudah dipersempit dengan batasan arsitektur (presentation → domain
← data, domain murni Dart, fungsi < 40 baris). Prompt kabur ("buatkan search
yang keren") menghasilkan logika di widget yang sulit diuji. Setelah prompt
dipersenjatai formula 5 slot, outputnya modular dan siap diuji.

**Satu refactor apa yang saya lakukan pada kode AI?**
Memindahkan aturan filter dari `notes_page.dart` ke `SearchNotes` di domain,
mengekstrak `SearchEmptyState`, dan memindahkan state query ke
`SearchQueryNotifier`. Halaman utama menyusut banyak baris dan aturan bisnis
bisa diuji tanpa Flutter binding.

**Keputusan terima/tolak mana yang paling sulit?**
Menolak usulan AI untuk filtering via SQLite `LIKE` pada setiap ketikan. Secara
arsitektural terdengar native, tapi tanpa debounce akan menimbulkan disk churn
dan frame drop. In-memory filtering pada data yang sudah dimuat lebih halus
untuk aplikasi catatan offline lokal.

## Tanggung jawab teknis

AI membantu generate dan review awal, tetapi semua keputusan terima/tolak,
refactor, dan verifikasi dilakukan oleh saya. Dokumen ini (prompt, output,
tabel usulan-vs-keputusan, dan bukti analyze + test) disimpan di `docs/`
menurut checklist codelab Minggu 9.
