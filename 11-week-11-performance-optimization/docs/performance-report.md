# Performance Report - Week 11

Laporan optimasi performa `week11_perf` (basis `week10_ai_chat`).
Temuan mentahnya ada di [`performance-findings.md`](performance-findings.md).

Nama: M.Adhitya Yusuf Al-Ayyubi (NIM 244107020045, Kelas TI-2H)

## 1. Baseline sebelum optimasi

Metode: harness `FrameTiming` internal (`/performance`), skenario tetap
— 300 catatan, scroll otomatis 250 px per 50 ms selama 4,5 detik,
diukur di build web Chrome. Di mesin saya tidak ada emulator atau
perangkat Android yang terhubung, jadi angka frame ini adalah angka
web, bukan angka HP. Saya tidak mengklaim sebaliknya.

| Run | Frame | Jank | Rata-rata | P95 | Worst | Build | Raster |
|---|---|---|---|---|---|---|---|
| 1 | 181 | 2 (1,1%) | 7,48 ms | 12,10 ms | 113,20 ms | 3,19 ms | 4,29 ms |
| 2 | 177 | 4 (2,3%) | 8,59 ms | 13,30 ms | 148,60 ms | 3,79 ms | 4,80 ms |

Bukti kedua yang lebih tajam: test rebuild **merah**. Saat toggle
offline diubah, `NoteTile` di daftar ikut dibangun ulang karena
halaman menonton `forceOfflineProvider` di level atas. Screenshot
angka before ada di `screenshots/before-profile.png`.

## 2. Optimasi yang saya terapkan

1. **Consumer scoped di halaman daftar** (dampak terbesar).
   `_OfflineBanner`, `_SearchField`, `_SyncBar`, dan `_NotesList`
   sekarang menonton providernya masing-masing. Halaman hanya
   menonton `notesProvider`. Toggle offline sekarang hanya
   membangun ulang banner, bukan daftar.
2. **Riverpod `select`** — untuk `dirtyCountProvider` di `_SyncBar`
   dan untuk tema di `_Root` (`darkModeProvider.select((v) => v.value ?? false)`).
3. **`RepaintBoundary` eksplisit + `const`** di `NoteTile`.
   Catatan jujur: `ListView.builder` sudah menambah boundary per
   item secara otomatis, jadi boundary eksplisit ini terutama
   menjaga tile saat dipakai di luar builder. Saya tidak
   mengklaimnya sebagai sumber utama percepatan.
4. **`dispose()` controller dialog** tambah catatan (memory,
   temuan #6 di findings).
5. **Harness + test sebagai bukti** — halaman benchmark FrameTiming
   dan test performa yang mengukur rebuild, lazy loading, dan
   kecepatan filter domain asli.

`ListView.builder` sendiri sudah lazy dari Week 9; itu saya
pertahankan, bukan saya klaim sebagai optimasi baru.

## 3. Hasil setelah optimasi

Harness yang sama, skenario yang sama, 2 run:

| Run | Frame | Jank | Rata-rata | P95 | Worst | Build | Raster |
|---|---|---|---|---|---|---|---|
| 1 | 180 | 3 (1,7%) | 7,88 ms | 12,60 ms | 119,50 ms | 3,26 ms | 4,61 ms |
| 2 | 181 | 5 (2,8%) | 8,43 ms | 14,30 ms | 121,90 ms | 3,62 ms | 4,80 ms |

Screenshot sesudah ada di `screenshots/after-profile.png`.

**Interpretasi jujur:** angka frame harness praktis tidak berubah
(rentang rata-rata before 7,48–8,59 ms dan after 7,88–8,43 ms
saling tumpang tindih). Itu masuk akal: biaya scroll didominasi
layout + raster tile yang terlihat, bukan oleh rebuild toggle.
Klaim "frame jadi X% lebih cepat" akan jadi placebo kalau saya
tulis dari angka sekecil ini.

Yang benar-benar berubah bisa dibuktikan secara deterministik:
test rebuild yang tadinya **merah** (NoteTile ikut rebuild saat
toggle) sekarang **hijau** (tidak ada NoteTile di daftar widget
kotor). Perbaikan saya ada di pekerjaan yang dibuang, bukan di
angka frame web yang kebetulan.

## 4. Verifikasi

```
flutter analyze                              -> No issues found!
dart format --set-exit-if-changed lib test   -> 0 changed
flutter test                                 -> 39 test lulus
```

Test performa di `test/performance_test.dart` (7 test): perhitungan
`PerformanceSummary`, `RepaintBoundary` di `NoteTile`, benchmark
`SearchNotes` asli 10.000 catatan < 50 ms, lazy loading 200 tile
(< 20 terpasang), isolasi rebuild toggle offline, dan fetch 1.000
catatan < 100 ms.

## 5. Trade-off

- Consumer scoped membuat struktur widget lebih berlapis:
  halaman daftar sekarang punya 4 widget kecil khusus. Yang dibayar
  sepadan karena satu toggle tidak lagi menyentuh seluruh daftar.
- `select` menambah satu baris yang harus dipahami pembaca baru,
  tapi mencegah rebuild saat `AsyncValue` berganti loading → data.
- `RepaintBoundary` eksplisit di tile yang sudah di dalam
  `ListView.builder` praktis redundan — saya pertahankan karena
  tile yang sama dipakai harness benchmark, dan risikonya kecil.
- Harness FrameTiming di web headless punya varians antar-run
  yang terlihat (worst frame 113–149 ms). Karena itu saya pakai
  rentang 2 run, bukan satu angka tunggal.

## 6. Refleksi

**Optimasi mana yang berdampak terbesar?**
Memisahkan banner offline (dan provider lain) jadi Consumer scoped.
Bukan karena angka frame berubah — harness menunjukkan tidak
berubah signifikan — tapi karena pekerjaan yang dibuang itu nyata
dan bisa diukur test: sebelumnya 9 `NoteTile` ikut dibangun ulang
oleh satu toggle kecil, sekarang nol.

**Bagaimana verifikasi bukan placebo?**
Test rebuild-nya saya jalankan dulu di kode lama dan hasilnya
merah. Jadi test itu terbukti bisa gagal; hijau sekarang bukan
karena test-nya longgar. Benchmark `SearchNotes` juga sekarang
memakai use case asli, bukan salinan. Sebaliknya, untuk frame
harness saya justru melaporkan tidak ada perubahan signifikan —
itu tanda pengukurannya tidak saya paksa jadi kabar baik.

**Kapan optimasi prematur dihindari?**
Pagination, `CachedNetworkImage`, dan cache repository tidak saya
tambah: data masih lokal SQLite skala kecil dan harness tidak
menunjukkan bottleneck di jaringan/gambar. Kalau nanti daftar
sampai ribuan item di perangkat nyata dan P95-nya buruk, urutan
pertama yang saya kerjakan adalah pagination + profile ulang di
device, bukan menebak dari kode.
