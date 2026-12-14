// ignore_for_file: avoid_relative_lib_imports

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:week12_testing/core/failures.dart';
import 'package:week12_testing/features/notes/domain/entities/note.dart';
import 'package:week12_testing/features/notes/domain/repositories/note_repository.dart';
import 'package:week12_testing/features/notes/presentation/pages/note_detail_page.dart';
import 'package:week12_testing/features/notes/presentation/pages/notes_page.dart';
import 'package:week12_testing/features/notes/presentation/providers/notes_providers.dart';

// ---------------------------------------------------------------------------
// Repository palsu yang menyimpan perubahan di memori selama test berlangsung.
// Berbeda dari FakeNoteRepository di test/ yang hanya membaca list tetap,
// _StoringFakeRepo benar-benar menyimpan catatan baru dan menghapus catatan
// sehingga alur lengkap (tambah → lihat di daftar) bisa diuji.
// ---------------------------------------------------------------------------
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

// ---------------------------------------------------------------------------
// Harness: MaterialApp.router minimal — tidak butuh SQLite maupun prefs.
// Hanya route / dan /note/:id yang diperlukan untuk ketiga skenario.
// ---------------------------------------------------------------------------
Widget _buildTestApp(_StoringFakeRepo repo) {
  return ProviderScope(
    overrides: [noteRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp.router(
      routerConfig: GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (context, state) => const NotesPage()),
          GoRoute(
            path: '/note/:id',
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
              final extra = state.extra;
              return NoteDetailPage(
                noteId: id,
                initial: extra is Note ? extra : null,
              );
            },
          ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Data awal untuk seluruh skenario.
// ---------------------------------------------------------------------------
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
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Alur utama aplikasi catatan', () {
    // -----------------------------------------------------------------------
    // S1 – Tambah catatan baru
    // Memastikan FAB membuka dialog, judul tersimpan, dan catatan baru
    // langsung muncul di daftar tanpa restart aplikasi.
    // -----------------------------------------------------------------------
    testWidgets('S1 – tambah catatan baru muncul di daftar setelah simpan', (
      tester,
    ) async {
      final repo = _StoringFakeRepo(List.of(_seedNotes));
      await tester.pumpWidget(_buildTestApp(repo));
      await tester.pumpAndSettle();

      // Daftar awal tiga catatan terbaca.
      expect(find.text('Belajar Flutter'), findsOneWidget);
      expect(find.text('Rencana Akhir Pekan'), findsOneWidget);
      expect(find.text('Daftar Belanja'), findsOneWidget);

      // Buka dialog tambah catatan lewat FAB.
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Catatan baru'), findsOneWidget);

      // Isi judul — ambil TextField pertama di dalam AlertDialog.
      final titleField = find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          )
          .first;
      await tester.enterText(titleField, 'Catatan Integrasi');
      await tester.pumpAndSettle();

      // Tekan Simpan.
      await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
      await tester.pumpAndSettle();

      // Dialog sudah tutup dan catatan baru ada di daftar.
      expect(find.text('Catatan baru'), findsNothing);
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
        final repo = _StoringFakeRepo(List.of(_seedNotes));
        await tester.pumpWidget(_buildTestApp(repo));
        await tester.pumpAndSettle();

        // Ketik query — hanya catatan berjudul "Belajar Flutter" cocok.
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
    // S3 – Buka detail catatan
    // Memastikan tap pada tile menavigasi ke halaman detail dan menampilkan
    // judul serta isi catatan yang benar.
    // -----------------------------------------------------------------------
    testWidgets(
      'S3 – tap tile membuka halaman detail dengan judul dan isi catatan',
      (tester) async {
        final repo = _StoringFakeRepo(List.of(_seedNotes));
        await tester.pumpWidget(_buildTestApp(repo));
        await tester.pumpAndSettle();

        // Tap tile catatan pertama.
        await tester.tap(find.text('Belajar Flutter'));
        await tester.pumpAndSettle();

        // Halaman detail menampilkan judul dan isi.
        expect(find.text('Belajar Flutter'), findsOneWidget);
        expect(find.text('State management dengan Riverpod.'), findsOneWidget);
      },
    );
  });
}
