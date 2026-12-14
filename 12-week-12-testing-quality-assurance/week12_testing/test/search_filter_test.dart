import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing/features/notes/domain/entities/note.dart';
import 'package:week12_testing/features/notes/domain/usecases/search_notes.dart';

void main() {
  final search = const SearchNotes();
  final notes = [
    Note(
      id: 1,
      title: 'Belanja bulanan',
      body: 'susu dan telur',
      updatedAt: DateTime(2026, 10, 1),
    ),
    Note(
      id: 2,
      title: 'Belajar Flutter',
      body: 'Riverpod dan SQLite',
      updatedAt: DateTime(2026, 10, 2),
    ),
    Note(
      id: 3,
      title: 'Jadwal kuliah',
      body: 'Senin: Pemrograman Mobile',
      updatedAt: DateTime(2026, 10, 3),
    ),
  ];

  group('SearchNotes (aturan filter catatan)', () {
    test('query kosong mengembalikan semua catatan', () {
      expect(search(notes, ''), hasLength(3));
      expect(search(notes, '   '), hasLength(3));
    });

    test('filter abaikan huruf besar/kecil', () {
      expect(search(notes, 'belanja'), hasLength(1));
      expect(search(notes, 'BELANJA'), hasLength(1));
    });

    test('query di-trim sebelum dibandingkan', () {
      expect(search(notes, '  flutter  '), hasLength(1));
    });

    test('query tak cocok kembalikan kosong', () {
      expect(search(notes, 'zzz-tak-ada'), isEmpty);
    });

    test('pencarian menembus isi catatan', () {
      expect(search(notes, 'senin'), hasLength(1));
    });
  });
}
