# AI Challenge - Week 10

Catatan **AI Prompt Challenge** saya di praktikum Integrasi Fitur AI:
prompt 5 slot yang saya pakai, output awal AI, verifikasi, keputusan final,
dan bukti tes.

Nama: M.Adhitya Yusuf Al-Ayyubi (NIM 244107020045, Kelas TI-2H)

## 1. Prompt yang saya pakai

Promptnya saya susun dengan formula 5 slot dari modul, disesuaikan ke
context project notes + search yang sudah ada di Week 9:

```
Peran: Senior Flutter Developer yang paham Clean Architecture dan
      Riverpod 3.x.
Konteks: Project Flutter feature-first (presentation -> domain <- data),
      Riverpod 3.x, Dio, flutter_secure_storage, SQLite (sqflite).
      Struktur fitur di lib/features/notes/ sudah ada dari Week 7-9.
      Saya mau tambah fitur AI chat baru di lib/features/ai/.
Tugas: Integrasikan fitur chat dengan Google Gemini API (generateContent)
      ke project yang ada. Tambah halaman obrolan, simpan API key di
      flutter_secure_storage, buat error handling ramah, dan fallback.
Batas: Jangan ubah arsitektur Week 7 (dependency rule tetap).
      Domain AI bebas Flutter/Dio/HTTP. Fungsi maksimal 50 baris.
      Sertakan test use case dan notifier.
Output: Entity pesan, repository interface, use case, implementasi Dio,
      notifier, halaman obrolan, widget bubble, dan test.
```

## 2. Output awal AI

AI menghasilkan draf `ai_repository_impl.dart` yang langsung memanggil
`http.post()` dari dalam notifier. Ada tiga masalah yang saya temukan
sebelum verifikasi:

1. `http.post()` dipanggil dari layer presentation, bukan data —
   melanggar Dependency Rule Week 7.
2. Respons JSON tidak divalidasi — `candidates[0]` bisa `null` atau
   `empty` kalau AI menolak, menyebabkan `NoSuchMethodError` di UI.
3. Tidak ada handling DioException — koneksi mati langsung crash UI.

## 3. Verifikasi saya

1. **Baca tiap baris** — tandai import `http` yang seharusnya tidak ada
   di data layer kalau pakai Dio (sudah ada di project).
2. **Cek import domain** — grep `package:flutter|package:sqflite|package:dio`
   di `lib/features/ai/domain/` → 0 hasil ✓.
3. **Cek API** — endpoint Gemini `generateContent` benar, model
   `gemini-1.5-flash` tersedia di `pub.dev` dan dokumentasi Google.
4. **`flutter analyze`** — nol issue setelah refactor.
5. **Test** — `AskAi` use case (3 case) + `AiChatNotifier` (4 case)
   dengan `FakeAiRepository`.
6. **Uji manual** — lewat demo override (`?demo=ai-chat-reply`)
   di Chrome.

## 4. Yang saya perbaiki

- Pindahkan pemanggilan HTTP dari notifier ke `AiRepositoryImpl`
  (layer data), memakai `Dio` yang sudah ada di project.
- Tambah validasi respons JSON: cek `candidates` tidak empty,
  cek `parts[0]['text']` ada, kalau tidak → `NetworkFailure`
  dengan pesan ramah.
- Tambah handling `DioException` per tipe error
  (`connectionTimeout` → "koneksi ke AI terlalu lama", dst.).
- API key dibaca dari `flutter_secure_storage`, bukan dari
  `SharedPreferences` atau env variable.
- Demo override `aiRepositoryProvider` dengan `FakeAiRepository`
  di `main.dart` agar screenshot tidak bergantung ke API sungguhan.

## 5. Tabel usulan AI vs keputusan saya

| # | Usulan AI | Level | Keputusan | Alasan teknis & bukti |
|---|---|---|---|---|
| 1 | Panggil HTTP langsung dari notifier | Blocker | Ditolak + pindah ke data layer | Melanggar Dependency Rule Week 7; grep di domain = 0 hasil. |
| 2 | Simpan API key di `SharedPreferences` | Blocker | Ditolak | SharedPreferences bisa dibaca semua aplikasi; ganti `flutter_secure_storage` (native secure storage). |
| 3 | Tambah `image_picker` + OCR sekaligus | Saran | Ditolak | Scope Week 10 satu fitur (chat); OCR butuh kamera + file I/O, lebih cocok di minggu lain. Fokus di chat + error handling. |
| 4 | Tambah retry otomatis 3× kalau AI gagal | Saran | Ditolak | Fallback yang diminta modul adalah "coba lagi nanti atau mode offline" — retry otomatis justru membakar biaya API. |

## 6. Bukti akhir

- `flutter analyze`: No issues found (`analyze_output.txt`).
- `dart format --set-exit-if-changed lib test`: 0 changed (`format_output.txt`).
- `flutter test`: 32 test lulus (`test_output.txt`).
- Grep domain AI bebas framework: 0 hasil (`grep_output.txt`).

Screenshot bukti: `screenshots/04-grep.png`, `screenshots/05-machines.png`.

## 7. Refleksi saya

**Fitur AI mana yang saya integrasikan dan mengapa?**
Saya pilih fitur **chat dengan Gemini** karena paling representatif dari
pola "LLM API → mobile" — satu API call ke cloud, response streaming ke UI,
error handling, dan privasi (API key di secure storage).

**Bagaimana saya melindungi privasi pengguna?**
1. API key tidak pernah ada di kode sumber — hanya di
   `flutter_secure_storage` (Keychain/iOS, Android Keystore).
2. System prompt dilarang meminta data pribadi
   ("Jangan memberikan data pribadi atau rahasia").
3. Pertanyaan user tidak di-cache atau dikirim ke backend saya
   (langsung ke Gemini API).
4. Screenshot tidak menampilkan API key (screenshot di `?demo=`
   memakai fake repository, bukan API key asli).

**Fallback apa yang saya sediakan kalau layanan AI error?**
1. Pesan error ramah per tipe: koneksi → "periksa koneksi internet",
   timeout → "koneksi ke AI terlalu lama", HTTP 4xx/5xx →
   "layanan AI menolak permintaan".
2. User bisa klik "Coba lagi" (tombol kirim masih aktif setelah error).
3. Clear chat tersedia (ikon delete di app bar) untuk reset obrolan.

**Satu hal yang saya pelajari tentang UX fitur AI di mobile?**
Indikator loading yang jelas penting — user perlu tahu apakah AI sedang
menghitung atau aplikasi hang. Saya pakai `CircularProgressIndicator`
hanya saat `isLoading == true`, dan error message selalu tampil
di bawah pesan terakhir.
