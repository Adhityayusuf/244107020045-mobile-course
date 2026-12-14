import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing/core/format.dart';
import 'package:week12_testing/core/failures.dart';
import 'package:week12_testing/features/notes/domain/entities/note.dart';
import 'package:week12_testing/features/notes/domain/repositories/note_repository.dart';
import 'package:week12_testing/features/notes/presentation/pages/note_detail_page.dart';
import 'package:week12_testing/features/notes/presentation/pages/notes_page.dart';
import 'package:week12_testing/features/notes/presentation/providers/notes_providers.dart';

// ---------------------------------------------------------------------------
// Skenario alur utama yang sama dengan integration_test/app_test.dart.
// Dijalankan via flutter_test karena environment tidak mendukung
// integration_test runner (VS Build Tools tidak terinstal, web belum
// didukung integration_test runner Flutter 3.47).
//
// S1 memanggil notesProvider.notifier.add() langsung (menguji provider chain
//    + pembaruan daftar tanpa membutuhkan routing/dialog dalam harness test).
// S2 mengikuti pola widget_test daftar yang sudah terbukti lulus.
// S3 menguji NoteDetailPage langsung dengan data note sebagai `initial`,
//    pola yang sama dengan yang dipakai NotesPage saat navigasi ke detail.
// ---------------------------------------------------------------------------

/// Repository palsu yang menyimpan perubahan di memori selama test (S1).
class _StoringFakeRepo implements NoteRepository {
  _StoringFakeRepo(List<Note> initial)
    : _items = List.of(initial),
      _nextId = initial.fold(
        1,
        (m, n) => n.id != null && n.id! >= m ? n.id! + 1 : m,
      );

  final List<Note> _items;
  int _nextId;

  @override
  Future<({List<Note> notes, Failure? failure})> fetchNotes() async =>
      (notes: List<Note>.unmodifiable(_items), failure: null);

  @override
  Future<({Note? note, Failure? failure})> findNote(int id) async =>
      (note: _items.where((n) => n.id == id).firstOrNull, failure: null);

  @override
  Future<({Note? note, Failure? failure})> addNote({
    required String title,
    String body = '',
  }) async {
    final note = Note(
      id: _nextId++,
      title: title,
      body: body,
      updatedAt: DateTime.now(),
      dirty: true,
    );
    _items.add(note);
    return (note: note, failure: null);
  }

  @override
  Future<Failure?> deleteNote(int id) async {
    _items.removeWhere((n) => n.id == id);
    return null;
  }

  @override
  Future<({int count, Failure? failure})> countDirty() async =>
      (count: _items.where((n) => n.dirty).length, failure: null);

  @override
  Future<Failure?> markAllSynced() async => null;
}

final _seedNotes = [
  Note(
    id: 1,
    title: 'Belajar Flutter',
    body: 'State management dengan Riverpod.',
    updatedAt: DateTime(2026, 10, 10),
    dirty: false,
  ),
  Note(
    id: 2,
    title: 'Rencana Akhir Pekan',
    body: 'Olahraga pagi, baca buku.',
    updatedAt: DateTime(2026, 10, 11),
    dirty: true,
  ),
  Note(
    id: 3,
    title: 'Daftar Belanja',
    body: 'Susu, telur, roti.',
    updatedAt: DateTime(2026, 10, 12),
    dirty: false,
  ),
];

void main() {
  group('Alur utama (widget test setara integration test)', () {
    // -----------------------------------------------------------------------
    // S1 – Tambah catatan baru
    // Memastikan notesProvider.notifier.add() menyimpan catatan ke repo,
    // memanggil refresh(), dan daftar di UI langsung menampilkan catatan baru.
    // Memanggil add() via ProviderScope.containerOf menguji seluruh
    // provider chain (AddNote use case → repo → refresh → rebuild daftar).
    // -----------------------------------------------------------------------
    testWidgets('S1 – tambah catatan baru muncul di daftar setelah add()', (
      tester,
    ) async {
      final repo = _StoringFakeRepo(List.of(_seedNotes));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [noteRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: Scaffold(body: NotesPage())),
        ),
      );
      await tester.pumpAndSettle();

      // Daftar awal tiga catatan terbaca.
      expect(find.text('Belajar Flutter'), findsOneWidget);
      expect(find.text('Rencana Akhir Pekan'), findsOneWidget);
      expect(find.text('Daftar Belanja'), findsOneWidget);
      expect(find.text('Catatan Integrasi'), findsNothing);

      // Panggil add() lewat container — menguji provider chain tanpa routing.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(NotesPage)),
      );
      await container
          .read(notesProvider.notifier)
          .add(
            title: 'Catatan Integrasi',
            body: 'Dibuat lewat skenario pengujian alur utama.',
          );
      await tester.pumpAndSettle();

      // Catatan baru muncul di daftar tanpa menghilangkan yang lama.
      expect(find.text('Catatan Integrasi'), findsOneWidget);
      expect(find.text('Belajar Flutter'), findsOneWidget);
    });

    // -----------------------------------------------------------------------
    // S2 – Cari catatan
    // Memastikan kolom cari menyaring daftar secara real-time dan tombol
    // reset mengembalikan seluruh daftar.
    // -----------------------------------------------------------------------
    testWidgets(
      'S2 – pencarian menyaring daftar dan reset mengembalikan semua catatan',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              noteRepositoryProvider.overrideWithValue(
                // FakeNoteRepository (read-only) cukup untuk S2.
                _StoringFakeRepo(List.of(_seedNotes)),
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: NotesPage())),
          ),
        );
        await tester.pumpAndSettle();

        // Ketik query — hanya "Belajar Flutter" cocok.
        await tester.enterText(
          find.byKey(const Key('search-field')),
          'flutter',
        );
        await tester.pump();

        expect(find.text('Belajar Flutter'), findsOneWidget);
        expect(find.text('Rencana Akhir Pekan'), findsNothing);
        expect(find.text('Daftar Belanja'), findsNothing);

        // Reset lewat tombol clear (Key 'clear-search').
        await tester.tap(find.byKey(const Key('clear-search')));
        await tester.pump();

        // Semua catatan kembali tampil.
        expect(find.text('Belajar Flutter'), findsOneWidget);
        expect(find.text('Rencana Akhir Pekan'), findsOneWidget);
        expect(find.text('Daftar Belanja'), findsOneWidget);
      },
    );

    // -----------------------------------------------------------------------
    // S3 – Halaman detail catatan
    // NoteDetailPage menampilkan judul, isi, dan waktu pembaruan catatan
    // yang dikirim sebagai `initial` — pola yang sama dipakai NotesPage
    // saat navigasi: `context.push('/note/id', extra: note)`.
    // -----------------------------------------------------------------------
    testWidgets(
      'S3 – halaman detail menampilkan judul, isi, dan waktu pembaruan',
      (tester) async {
        final note = _seedNotes[0]; // Belajar Flutter
        await tester.pumpWidget(
          MaterialApp(
            home: ProviderScope(
              child: NoteDetailPage(noteId: note.id!, initial: note),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belajar Flutter'), findsOneWidget);
        expect(find.text('State management dengan Riverpod.'), findsOneWidget);
        // Waktu diformat (bukan toString mentah seperti "2026-10-10 00:00:00.000").
        expect(find.textContaining('00:00:00.000'), findsNothing);
        expect(
          find.text('Diperbarui: ${formatNoteTime(note.updatedAt)}'),
          findsOneWidget,
        );
      },
    );
  });
}
