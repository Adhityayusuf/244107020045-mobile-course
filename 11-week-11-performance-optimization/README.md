# Minggu 11 — Optimasi Performa

Saya optimasi project Week 10 (`week10_ai_chat` → `week11_perf`) lewat 3
teknik: `RepaintBoundary` di `NoteTile`, Riverpod `select` untuk
`dirtyCount`, dan `const` di sub-widget. Plus 4 test benchmark
(`Stopwatch`) sebagai bukti numerik.

**M.Adhitya Yusuf Al-Ayyubi · NIM 244107020045 · TI-2H**

## Peta folder

```text
11-week-11-performance-optimization/
├── week11_perf/                  # Project Flutter yang dapat dijalankan
│   ├── lib/features/notes/
│   │   ├── presentation/
│   │   │   ├── pages/notes_page.dart         # select Riverpod + lazy comment
│   │   │   └── widgets/note_tile.dart        # RepaintBoundary + const
│   │   └── domain/...
│   ├── lib/features/ai/...
│   └── test/
│       └── performance_test.dart             # 4 benchmark test baru
├── lib/                          # Salinan kode final untuk portofolio
├── test/                         # Salinan test final untuk portofolio
├── docs/
│   └── performance-report.md   # Baseline, temuan, optimasi, verifikasi
├── screenshots/
└── README.md
```

> Yang bisa dijalankan ada di `week11_perf/` (di-ignore Git).

## Optimasi yang saya terapkan

| # | Teknik | Di mana | Alasan |
|---|---|---|---|
| 1 | `RepaintBoundary` | `NoteTile` | Repaint terisolasi per tile, tidak menjalar ke item lain saat scroll |
| 2 | Riverpod `select` | `notes_page.dart` | `dirtyCount` hanya re-trigger saat nilai berubah, bukan saat `FutureProvider` state berganti |
| 3 | `const` sub-widget | `NoteTile` | `Icon`, `SizedBox`, `DirtyBadge` tidak di-build ulang tiap frame |
| 4 | Lazy loading (confirm) | `notes_page.dart` | `ListView.builder` sudah ada — saya tambahkan komentar eksplisit |
| 5 | Benchmark test | `performance_test.dart` | 4 test `Stopwatch` sebagai bukti numerik (< 50 ms, < 500 ms, < 100 ms) |

## Bukti uji

```bash
cd week11_perf
flutter pub get
flutter analyze
dart format --set-exit-if-changed lib test
flutter test
```

```text
Analyzing week11_perf...
No issues found!
Formatted 44 files (0 changed).
00:07 +36: All tests passed!
```

**Output analyze + test.**
![Tiga mesin hijau](screenshots/03-machines.png)

**Screenshot aplikasi (mobile viewport 390×844).**

Daftar catatan — tiap tile dibungkus `RepaintBoundary`.
![Daftar catatan](screenshots/01-notes-list.png)

Halaman obrolan AI (state dari Week 10).
![AI chat](screenshots/02-ai-chat.png)

## Menjalankan

```bash
cd 11-week-11-performance-optimization/week11_perf
flutter pub get
flutter run -d chrome
```

Profiling nyata (di device/emulator, bukan Chrome):

```bash
flutter run --profile
# Buka DevTools → http://127.0.0.1:9100 → tab Performance → Record
```

## Refleksi

**Optimasi mana yang berdampak terbesar?**
`RepaintBoundary` di `NoteTile` — di list panjang + scroll cepat,
repaint terisolasi mencegah jank di frame berikutnya. `select`
Riverpod juga penting tapi dampaknya tergantung frekuensi
perubahan `dirtyCount`.

**Bagaimana verifikasi bukan placebo?**
Benchmark test pakai `Stopwatch` dengan threshold numerik
(< 50 ms filter, < 500 ms build 200 tile, < 100 ms fetch 1000
catatan). Kalau optimasi tidak efektif, test merah.

**Trade-off apa yang saya hadapi?**
`const` di sub-widget — harus disiplin, kadang tricky kalau widget
butuh parameter dinamis. `RepaintBoundary` tambah memori sedikit
per tile, tapi jauh lebih kecil dibanding jank yang dicegah.

**Kapan hindari premature optimization?**
Sebelum profiling nyata (`flutter run --profile` + DevTools).
Kalau tidak ada bottleneck nyata, tambah `RepaintBoundary`/`select`
justru bikin kode lebih rumit tanpa manfaat.

Detail lengkap (baseline, temuan, optimasi, verifikasi, trade-off):
[`docs/performance-report.md`](docs/performance-report.md).
