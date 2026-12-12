# Minggu 10 — Integrasi Fitur AI

Saya tambahkan fitur **chat AI (Gemini)** ke project notes yang sudah ada
dari Week 5–9. Obrolan streaming, API key di secure storage, pesan error
yang ramah, dan fallback kalau AI mati.

**M.Adhitya Yusuf Al-Ayyubi · NIM 244107020045 · TI-2H**

## Peta folder

```text
10-week-10-ai-feature-integration/
├── week10_ai_chat/               # Project Flutter yang dapat dijalankan
│   ├── lib/features/ai/
│   │   ├── domain/
│   │   │   ├── entities/ai_message.dart        # entity murni
│   │   │   ├── repositories/ai_repository.dart # interface
│   │   │   └── usecases/ask_ai.dart            # use case
│   │   ├── data/
│   │   │   └── repositories/ai_repository_impl.dart  # Dio + Gemini
│   │   └── presentation/
│   │       ├── providers/ai_providers.dart     # notifier
│   │       ├── pages/ai_chat_page.dart         # halaman obrolan
│   │       └── widgets/ai_message_bubble.dart
│   ├── lib/pages/settings_page.dart  # input API key
│   └── test/
│       ├── ask_ai_test.dart              # 3 test use case
│       ├── ai_chat_notifier_test.dart    # 4 test notifier
│       └── ... (test lama notes/search tetap ada)
├── lib/                        # Salinan kode final untuk portofolio
├── test/                       # Salinan test final untuk portofolio
├── docs/
│   └── ai-challenge.md         # Prompt, verifikasi, keputusan, refleksi
├── screenshots/
└── README.md
```

> Yang bisa dijalankan ada di `week10_ai_chat/` (di-ignore Git).

## Fitur yang dikerjakan

- **Obrolan chat AI** di `lib/features/ai/presentation/pages/ai_chat_page.dart`.
- **API key di secure storage** (`flutter_secure_storage`), input di halaman Pengaturan.
- **Streaming response Gemini** (model `gemini-1.5-flash`) lewat Dio.
- **Error handling ramah**: timeout → "koneksi ke AI terlalu lama",
  HTTP 4xx → "layanan AI menolak permintaan", koneksi mati → "periksa
  koneksi internet".
- **Fallback**: tombol coba lagi, clear chat, pesan error di bawah
  pesan terakhir.
- **Demo override** (`?demo=ai-chat-reply`) memakai `FakeAiRepository`
  agar screenshot tidak bergantung ke API key asli.

## Tabel risiko & mitigasi

| Risiko | Mitigasi |
|---|---|
| API key bocor di kode | `flutter_secure_storage` (Keychain/Keystore), bukan `SharedPreferences` |
| Biaya API melonjak | 1 request per pesan, `maxOutputTokens=512`, no auto-retry |
| AI down / error | Pesan ramah per tipe error + tombol coba lagi |
| Data pribadi terkirim | System prompt melarang minta data pribadi; user input hanya teks chat |

## Bukti uji

```bash
cd week10_ai_chat
flutter pub get
flutter analyze
dart format --set-exit-if-changed lib test
flutter test
```

```text
Analyzing week10_ai_chat...
No issues found!
Formatted 43 files (0 changed).
00:07 +32: All tests passed!
```

**Output analyze.**
![flutter analyze](screenshots/05-machines.png)

**Output test.**
![flutter test](screenshots/05-machines.png)

**Bukti domain steril (grep: 0 hasil).**
![Bukti grep](screenshots/04-grep.png)

**Screenshot aplikasi (mobile viewport 390×844).**

Halaman obrolan AI (kosong, warning API key belum diatur).
![Chat kosong](screenshots/01-ai-chat-empty.png)

Halaman Pengaturan — input API key Gemini.
![Pengaturan](screenshots/02-ai-settings.png)

Obrolan AI dengan balasan (demo fake, tanpa API key asli).
![Balasan AI](screenshots/03-ai-chat-reply.png)

## Menjalankan

```bash
cd 10-week-10-ai-feature-integration/week10_ai_chat
flutter pub get
flutter run -d chrome   # buka http://localhost:5000
```

Demo deterministik (hanya web): `?demo=ai-chat-reply`.

Untuk penggunaan nyata:
1. Buka **Pengaturan** → masukkan API key Gemini.
2. Buka **Asisten AI** → ketik pertanyaan → tombol **Kirim**.

Membuat ulang screenshot:

```bash
flutter build web --release
python screenshots/take_screenshots.py
```

## Refleksi

**Fitur AI mana yang saya integrasikan dan mengapa?**
Saya pilih **chat dengan Gemini** karena mewakili pola integrasi LLM
API paling umum: satu HTTP request ke cloud, respons streaming,
error handling, dan privasi (API key di secure storage).

**Bagaimana saya melindungi privasi?**
API key hanya di `flutter_secure_storage` (Keychain/iOS, Keystore/Android),
bukan di `SharedPreferences` atau kode. System prompt melarang AI
meminta data pribadi. Screenshot demo memakai fake repository,
bukan API key asli.

**Fallback apa yang saya sediakan?**
Pesan error ramah per tipe (timeout/koneksi/HTTP 4xx),
tombol "Coba lagi" masih aktif, clear chat di app bar.

**Satu hal yang saya pelajari tentang UX fitur AI di mobile?**
Indikator loading yang jelas penting — user harus tahu AI sedang
menghitung atau aplikasi hang. Saya pakai `CircularProgressIndicator`
hanya saat `isLoading=true`, dan error selalu tampil di bawah
pesan terakhir.

Detail lengkap: [`docs/ai-challenge.md`](docs/ai-challenge.md).
