# Minggu 11 — Optimasi Performa

Saya optimasi project Week 10 (`week10_ai_chat` → `week11_perf`).
Yang paling berdampak buat saya bukan angka frame yang kebetulan
naik-turun, tapi pekerjaan rebuild yang berhasil dibuang — dan itu
bisa saya buktikan pakai test yang tadinya merah.

**M.Adhitya Yusuf Al-Ayyubi · NIM 244107020045 · TI-2H**

## Peta folder

```text
11-week-11-performance-optimization/
├── week11_perf/                  # Project Flutter yang dapat dijalankan
│   ├── lib/features/notes/presentation/pages/notes_page.dart
│   │                               # _OfflineBanner/_SearchField/_SyncBar/_NotesList scoped
│   ├── lib/features/performance/   # Halaman benchmark FrameTiming (/performance)
│   ├── lib/core/performance_metrics.dart
│   └── test/performance_test.dart  # 7 test performa
├── lib/                          # Salinan kode final untuk portofolio
├── test/                         # Salinan test final untuk portofolio
├── docs/
│   ├── performance-findings.md   # Temuan + bukti + audit memory
│   └── performance-report.md     # Baseline, optimasi, hasil, trade-off
├── screenshots/
└── README.md
```

> Yang bisa dijalankan ada di `week11_perf/` (di-ignore Git).

## Optimasi yang saya terapkan

| # | Teknik | Di mana | Alasan |
|---|---|---|---|
| 1 | Consumer scoped | `notes_page.dart` | Toggle offline, ketikan cari, dan dirtyCount sekarang hanya membangun ulang widget kecilnya — bukan seluruh halaman |
| 2 | Riverpod `select` | `_SyncBar`, tema di `main.dart` | Rebuild hanya saat nilai yang dipakai berubah, bukan tiap `AsyncValue` berganti |
| 3 | `RepaintBoundary` + `const` | `NoteTile` | Boundary eksplisit menjaga tile di luar builder; `const` untuk ikon/badge statis |
| 4 | `dispose()` controller | Dialog tambah catatan | Controller yang tadinya menumpuk tiap dialog dibuka sekarang dibuang di `finally` |
| 5 | Harness FrameTiming + test | `/performance`, `performance_test.dart` | Pengukuran before/after bisa diulang dengan skenario yang sama |

## Hasil pengukuran

Skenario tetap: 300 catatan, scroll otomatis di halaman benchmark,
build web Chrome. Dua run untuk tiap sisi karena angkanya bergerak.

| | Sebelum | Sesudah |
|---|---|---|
| Frame | 181 / 177 | 180 / 181 |
| Jank | 2 / 4 | 3 / 5 |
| Rata-rata | 7,48 / 8,59 ms | 7,88 / 8,43 ms |
| P95 | 12,10 / 13,30 ms | 12,60 / 14,30 ms |

Rentangnya saling tumpang tindih, jadi saya tidak mengklaim frame
scroll jadi lebih cepat. Biaya scroll memang didominasi layout
tile yang terlihat, bukan rebuild toggle.

Yang berubah dan bisa dibuktikan: test rebuild toggle offline.
Di kode lama test itu **merah** (`NoteTile` ikut dibangun ulang
saat banner offline berubah). Setelah banner dipisah jadi
Consumer sendiri, test itu **hijau** — nol `NoteTile` yang
dibangun ulang.

**Sebelum optimasi — ❌ 9 tile ikut rebuild saat toggle offline.**
![Sebelum: 9 tile rebuild](screenshots/before-rebuild.png)

**Sesudah optimasi — ✅ 0 tile rebuild (Consumer scoped).**
![Sesudah: 0 tile rebuild](screenshots/after-rebuild.png)

**Benchmark FrameTiming sesudah optimasi.**
![Benchmark sesudah](screenshots/after-profile.png)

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
Formatted 46 files (0 changed).
00:03 +39: All tests passed!
```

**Output analyze + test.**
![Tiga mesin hijau](screenshots/03-machines.png)

**Screenshot aplikasi (mobile viewport 390×844).**

Daftar catatan.
![Daftar catatan](screenshots/01-notes-list.png)

Halaman obrolan AI (state dari Week 10).
![AI chat](screenshots/02-ai-chat.png)

## Menjalankan

```bash
cd 11-week-11-performance-optimization/week11_perf
flutter pub get
flutter run -d chrome
```

Halaman benchmark bisa dibuka dari ikon kecepatan di AppBar daftar,
atau di web lewat `?demo=performance`. Halaman itu meng-scroll
300 catatan sendiri selama ±4,5 detik lalu menampilkan ringkasan
frame-nya di bawah.

Profiling DevTools di perangkat nyata tetap bisa dilakukan dengan:

```bash
flutter run --profile -d <device>
# DevTools -> http://127.0.0.1:9100 -> tab Performance -> Record
```

Di mesin saya tidak ada emulator/HP Android yang terhubung, jadi
angka di atas saya ambil dari harness FrameTiming di build web —
keterbatasan itu saya tulis terus terang di laporan.

## Refleksi

**Optimasi mana yang berdampak terbesar?**
Memisahkan banner offline jadi Consumer scoped. Angka frame
harness tidak berubah signifikan, tapi pekerjaan yang dibuang
itu nyata: satu toggle kecil tadinya membangun ulang seluruh
daftar, sekarang tidak sama sekali. Test merah→hijau yang
membuktikannya.

**Bagaimana verifikasi bukan placebo?**
Test rebuild saya jalankan dulu di kode lama dan gagal. Jadi
hijau sekarang bukan karena test-nya longgar. Untuk frame,
justru saya laporkan apa adanya: tidak ada perubahan signifikan
di rentang before/after.

**Trade-off apa yang saya hadapi?**
Struktur halaman jadi lebih berlapis (empat widget kecil khusus).
`RepaintBoundary` eksplisit di dalam `ListView.builder` sebetulnya
redundan karena builder sudah menambahnya otomatis — saya
pertahankan dengan alasan tile yang sama dipakai di luar builder,
tapi saya tidak mengklaimnya sebagai percepatan utama.

**Kapan hindari premature optimization?**
Pagination dan cache gambar tidak saya tambah minggu ini. Data
masih lokal dan kecil, dan harness tidak menunjukkan bottleneck
di sana. Kalau nanti daftarnya ribuan item dan P95 buruk di
perangkat nyata, baru itu dikerjakan.

Detail lengkap: [`docs/performance-findings.md`](docs/performance-findings.md)
dan [`docs/performance-report.md`](docs/performance-report.md).
