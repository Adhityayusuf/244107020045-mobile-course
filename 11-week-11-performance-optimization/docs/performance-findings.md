# Temuan Profiling — Week 11

Dokumen ini adalah hasil Langkah 2 jobsheet: masalah yang saya temukan
sebelum optimasi, cara saya menemukannya, dan bukti bahwa masalah itu
nyata (bukan tebakan).

Nama: M.Adhitya Yusuf Al-Ayyubi (NIM 244107020045, Kelas TI-2H)

## Cara saya mengukur

Dua cara, karena tidak ada emulator/perangkat Android yang terhubung
di mesin saya (`flutter devices` hanya menunjukkan Windows, Chrome,
Edge):

1. **Test rebuild widget** — `debugPrintRebuildDirtyWidgets` mencatat
   widget mana yang dibangun ulang saat satu state kecil berubah.
   Ini deterministik: kalau daftar ikut rebuild, test merah.
2. **Harness FrameTiming internal** (`/performance`) — 300 catatan,
   scroll otomatis 250 px per 50 ms selama 4,5 detik, frame direkam
   lewat `SchedulerBinding.addTimingsCallback`. Skenario dibuat tetap
   supaya before/after sebanding. Diukur di build web Chrome;
   keterbatasannya saya tulis apa adanya di laporan.

## Temuan

| # | Temuan | Bukti | Perbaikan |
|---|---|---|---|
| 1 | Toggle offline me-rebuild seluruh halaman | `NotesPage.build` menonton `forceOfflineProvider`; test rebuild merah: `NoteTile` muncul di daftar widget kotor saat toggle | Banner dipisah jadi `_OfflineBanner` (Consumer sendiri) |
| 2 | Halaman menonton 4 provider sekaligus | Setiap ketikan pencarian membangun ulang kolom cari, sync bar, dan daftar; `dirtyCount` walau sudah `select`, tetap dibaca di level halaman | `_SearchField`, `_SyncBar`, `_NotesList` masing-masing Consumer scoped; halaman hanya menonton `notesProvider` |
| 3 | Tema dibaca sebagai `AsyncValue` utuh | `_Root` watch `darkModeProvider` lalu ambil `.value` — rebuild saat loading → data walau bool tidak berubah | `darkModeProvider.select((v) => v.value ?? false)` |
| 4 | `NoteTile` tanpa boundary/const eksplisit | Inspeksi `note_tile.dart`: tidak ada `RepaintBoundary`, `Icon`/`DirtyBadge` belum `const`. Catatan: `ListView.builder` sudah menambah boundary per item otomatis, jadi ini bukan sumber percepatan utama | Tambah `RepaintBoundary` eksplisit + `const` |
| 5 | Closure inline di item daftar | `onTap: () => context.push(...)` dan `onDismissed: (_) => ...` dibuat baru tiap item dibangun | Diganti tear-off method halaman (`_openNote`, `_removeNote`). Closure kecil yang menangkap `note` per item memang tidak bisa hilang sepenuhnya — itu wajar untuk item dinamis |
| 6 | Controller dialog tidak pernah di-dispose | `_openAddDialog` membuat 2 `TextEditingController` lokal tanpa `dispose()` — menumpuk tiap dialog dibuka | `await showDialog` lalu dispose di `finally` |

## Memory profiling (Langkah 5)

Saya tidak mengambil heap snapshot dari DevTools karena tidak ada
perangkat/emulator Android di mesin ini. Yang saya lakukan adalah
audit kepemilikan controller di jalur yang paling sering dibuka:

- `_searchCtrl` di halaman daftar: sudah di-dispose di `dispose()`
  halaman (sudah benar sebelum Week 11).
- Controller dialog tambah catatan: **belum** di-dispose → diperbaiki
  (temuan #6 di atas).
- Halaman benchmark: `ScrollController` di-dispose dan callback
  `FrameTiming` dicabut (`removeTimingsCallback`) saat halaman ditutup,
  supaya tidak ada listener yang tertinggal.

Keterbatasan: audit ini membuktikan tidak ada controller yang bocor
di jalur tersebut, tapi bukan pengganti heap snapshot DevTools.
Untuk tugas ini, bukti yang lebih kuat datang dari test rebuild.

## Baseline metrik (sebelum optimasi)

Dari harness FrameTiming, build web Chrome (headless), 2 run:

| Run | Frame | Jank | Rata-rata | P95 | Worst | Build | Raster |
|---|---|---|---|---|---|---|---|
| 1 | 181 | 2 (1,1%) | 7,48 ms | 12,10 ms | 113,20 ms | 3,19 ms | 4,29 ms |
| 2 | 177 | 4 (2,3%) | 8,59 ms | 13,30 ms | 148,60 ms | 3,79 ms | 4,80 ms |

Dan test rebuild **merah**: saat `forceOfflineProvider` di-toggle,
`NoteTile` ikut masuk daftar widget yang dibangun ulang.
