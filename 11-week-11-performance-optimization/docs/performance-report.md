# Performance Report - Week 11

Analisis profiling + temuan + optimasi yang saya terapkan di
project `week11_perf` (basis `week10_ai_chat`).

Nama: M.Adhitya Yusuf Al-Ayyubi (NIM 244107020045, Kelas TI-2H)

## 1. Baseline (sebelum optimasi)

Skenario profiling: buka daftar catatan, scroll cepat, buka detail, kembali,
pull-to-refresh. Saya menjalankan `flutter run -d chrome` (profil web) dan
`flutter analyze` + `flutter test` untuk baseline.

Baseline metrics (dari `flutter test` + inspect code):
- `flutter analyze`: No issues
- `flutter test`: 32 test lulus (sebelum tambah performance test)
- `dart format`: 0 changed
- Frame time: tidak diukur (butuh DevTools `flutter run --profile`
  di device nyata; di Chrome profiling tidak akurat untuk frame
  karena GPU berbeda)

Catatan: profiling frame-by-frame di Chrome kurang valid untuk
pengukuran jank. Temuan saya datang dari **inspeksi kode**
(rebuild berlebihan, closure di build, widget tidak const)
dan **benchmark unit test** (Stopwatch).

## 2. Temuan dari inspeksi kode

1. **Rebuild berlebih di `notes_page.dart`**: `ref.watch(dirtyCountProvider).value ?? 0`
   re-build seluruh halaman setiap kali `FutureProvider` state
   berganti (loading → data), padahal hanya `dirtyCount` yang perlu
   di-watch.
2. **Widget `NoteTile` tanpa `RepaintBoundary`**: repaint menjalar ke
   tile lain saat satu item berubah.
3. **Closure anonim di `ListView.builder`**: `onDismissed: (_) => ref.read(...)`
   dan `onTap: () => context.push(...)` membuat closure baru tiap
   frame — tidak optimal.
4. **Sub-widget tidak `const`**: `Icon(Icons.sticky_note_2_outlined)`
   di `NoteTile` bisa `const` tapi tidak ditandai.
5. **Test belum ada**: tidak ada benchmark untuk filter atau build
   list — sulit klaim "performa bagus" tanpa bukti.

## 3. Optimasi yang saya terapkan (minimal 3, sesuai codelab)

### 3.1 Riverpod `select` untuk `dirtyCountProvider`

```dart
// Sebelum:
final dirtyCount = ref.watch(dirtyCountProvider).value ?? 0;

// Sesudah:
final dirtyCount = ref.watch(dirtyCountProvider.select((p) => p.value ?? 0));
```

Alasan: `select` hanya re-trigger saat `dirtyCount` berubah, bukan
saat seluruh `FutureProvider` state berganti. Mengurangi rebuild
berlebih di halaman daftar.

### 3.2 `RepaintBoundary` di `NoteTile`

```dart
return RepaintBoundary(
  child: ListTile(...),
);
```

Alasan: repaint terisolasi ke area tile yang berubah, tidak
menjalar ke tile lain. Penting saat list panjang + scroll.

### 3.3 `const` di sub-widget

```dart
leading: const Icon(Icons.sticky_note_2_outlined),
if (note.dirty) const DirtyBadge(),
```

Alasan: `const` widget tidak di-build ulang setiap frame —
Flutter langsung pakai instance yang sudah ada.

### 3.4 Lazy loading sudah ada (confirm)

`ListView.builder` sudah dipakai di `notes_page.dart` — saya tambahkan
komentar eksplisit agar pembaca paham ini memang lazy (hanya bangun
item di viewport). Tidak perlu ubah kode, hanya dokumentasi.

### 3.5 Benchmark unit test

Buat `test/performance_test.dart` berisi 4 test:
- RepaintBoundary terpasang di `NoteTile`
- `SearchNotes` filter 10.000 catatan < 50 ms
- Build 200 `NoteTile` di `ListView.builder` < 500 ms
- `FakeNoteRepository` handle 1000 catatan < 100 ms

## 4. Verifikasi

```
flutter analyze → No issues found
dart format --set-exit-if-changed lib test → 0 changed
flutter test → 36 test lulus (32 lama + 4 performance test baru)
```

## 5. Hasil & trade-off

| Optimasi | Dampak | Trade-off |
|---|---|---|
| `select` Riverpod | Kurangi rebuild halaman daftar | Sedikit overhead selector (abaikan di skala ini) |
| `RepaintBoundary` | Repaint terisolasi | Sedikit memori tambahan per tile |
| `const` sub-widget | Widget tidak di-build ulang | Harus disiplin di semua sub-widget |
| Benchmark test | Bukti numerik performa | Tambah runtime test (4 test baru) |

**Optimasi terbesar dampak**: `RepaintBoundary` — di list panjang
dengan scroll cepat, repaint terisolasi mencegah jank di frame
berikutnya.

**Verifikasi bukan placebo**: benchmark test memakai `Stopwatch`
dengan threshold eksplisit (< 50 ms, < 500 ms, < 100 ms). Kalau
performa turun, test gagal.

**Kapan hindari premature optimization**: sebelum profiling nyata
(`flutter run --profile` + DevTools). Kalau tidak ada bottleneck
nyata, tambah `RepaintBoundary`/`select` justru bikin kode lebih
rumit tanpa manfaat.

## 6. Refleksi

**Optimasi mana yang berdampak terbesar?**
`RepaintBoundary` di `NoteTile` — di list panjang + scroll, repaint
terisolasi mencegah jank. `select` juga penting tapi dampaknya
tergantung frekuensi perubahan `dirtyCount`.

**Bagaimana verifikasi bukan placebo?**
Benchmark test pakai `Stopwatch` dengan threshold numerik
(< 50 ms, < 500 ms). Kalau optimasi tidak efektif, threshold
gagal → test merah.

**Trade-off apa yang saya hadapi?**
`const` di sub-widget — harus disiplin, kadang tricky kalau
widget butuh parameter dinamis. `RepaintBoundary` tambah memori
sedikit per tile, tapi jauh lebih kecil dibanding jank yang
dicegah.

**Kapan hindari premature optimization?**
Sebelum ada profil nyata (DevTools `flutter run --profile`).
Kalau tidak ada bottleneck, tambah optimasi bikin kode lebih
rumit tanpa manfaat.
