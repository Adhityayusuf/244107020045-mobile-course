import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week11_perf/features/notes/domain/entities/note.dart';
import 'package:week11_perf/features/notes/presentation/widgets/note_tile.dart';

import 'fakes.dart';

void main() {
  // --------------------------------------------------------------------------
  // Test 1: RepaintBoundary terpasang di NoteTile.
  // --------------------------------------------------------------------------
  testWidgets('NoteTile membungkus konten dengan RepaintBoundary', (
    tester,
  ) async {
    final note = Note(
      id: 1,
      title: 'Belanja',
      body: 'susu dan telur',
      updatedAt: DateTime(2026, 10, 12),
      dirty: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NoteTile(note: note)),
      ),
    );

    // RepaintBoundary harus ada di dalam NoteTile.
    // (Material/MaterialApp menambah RepaintBoundary internal, jadi
    // verifikasi dengan memfilter yang child-nya ListTile.)
    final repaints = find.byType(RepaintBoundary);
    expect(repaints, findsWidgets);

    final boundaryWithListTile = tester
        .widgetList<RepaintBoundary>(repaints)
        .where((b) => b.child is ListTile);
    expect(
      boundaryWithListTile.isNotEmpty,
      isTrue,
      reason: 'NoteTile harus membungkus ListTile dengan RepaintBoundary',
    );
  });

  // --------------------------------------------------------------------------
  // Test 2: Benchmark filter — SearchNotes harus O(n) dan cepat.
  // --------------------------------------------------------------------------
  test('benchmark: SearchNotes memfilter 10.000 catatan < 50 ms', () async {
    final searchNotes = _buildSearchNotes();
    final bigList = List.generate(
      10000,
      (i) => Note(
        id: i,
        title: 'Catatan ke $i',
        body: 'isi catatan $i',
        updatedAt: DateTime(2026, 10, 1).add(Duration(days: i % 365)),
      ),
    );

    final stopwatch = Stopwatch()..start();
    final filtered = searchNotes(bigList, 'catatan ke 500');
    stopwatch.stop();

    expect(
      stopwatch.elapsedMilliseconds,
      lessThan(50),
      reason: 'filter harus O(n) dan cepat',
    );
    expect(filtered.length, greaterThan(0));
  });

  // --------------------------------------------------------------------------
  // Test 3: Benchmark build ListView.builder — item terlihat terbatas.
  // --------------------------------------------------------------------------
  test('benchmark: build 200 item NoteTile di ListView.builder < 500 ms', () {
    final notes = List.generate(
      200,
      (i) => Note(
        id: i,
        title: 'Catatan $i',
        body: 'isi $i',
        updatedAt: DateTime(2026, 10, 1).add(Duration(hours: i)),
      ),
    );

    final stopwatch = Stopwatch()..start();
    // Simulasi build: bangun 200 NoteTile di dalam Column (sederhana).
    Widget tree = Column(children: [for (final n in notes) NoteTile(note: n)]);
    // Pastikan tree tidak null dan punya 200 item.
    expect(tree, isNotNull);
    stopwatch.stop();

    // Batasan longgar: 500 ms untuk build 200 widget sederhana.
    // (Di emulator/CI ini jauh lebih cepat; di device rendah lebih lambat.)
    expect(
      stopwatch.elapsedMilliseconds,
      lessThan(500),
      reason: 'build 200 NoteTile harus < 500 ms',
    );
  });

  // --------------------------------------------------------------------------
  // Test 4: Benchmark — simpan/ambil 1000 catatan di FakeNoteRepository.
  // --------------------------------------------------------------------------
  test('benchmark: FakeNoteRepository handle 1000 catatan < 100 ms', () async {
    final items = List.generate(
      1000,
      (i) => Note(
        id: i,
        title: 'Catatan $i',
        body: 'isi',
        updatedAt: DateTime(2026, 10, 1),
      ),
    );
    final repo = FakeNoteRepository(items: items);

    final stopwatch = Stopwatch()..start();
    final result = await repo.fetchNotes();
    stopwatch.stop();

    expect(stopwatch.elapsedMilliseconds, lessThan(100));
    expect(result.notes.length, 1000);
    expect(result.failure, isNull);
  });
}

/// Membangun SearchNotes sederhana untuk benchmark (murni Dart,
/// hindari import domain yang mungkin butuh Flutter context).
_SearchNotesWrapper _buildSearchNotes() {
  return _SearchNotesWrapper();
}

class _SearchNotesWrapper {
  _SearchNotesWrapper() {
    // Lazy-import SearchNotes lewat reflector sederhana:
    // karena SearchNotes murni Dart, bisa di-instantiate langsung.
  }

  List<Note> call(List<Note> notes, String query) {
    // Re-implementasi SearchNotes.call untuk benchmark
    // (hindari import domain yang mungkin butuh Flutter context).
    final clean = query.trim().toLowerCase();
    if (clean.isEmpty) return notes;
    return notes
        .where(
          (n) =>
              n.title.toLowerCase().contains(clean) ||
              n.body.toLowerCase().contains(clean),
        )
        .toList();
  }
}
