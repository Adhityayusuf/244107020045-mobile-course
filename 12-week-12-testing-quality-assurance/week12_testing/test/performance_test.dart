import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing/core/performance_metrics.dart';
import 'package:week12_testing/data/providers.dart';
import 'package:week12_testing/features/notes/domain/entities/note.dart';
import 'package:week12_testing/features/notes/domain/usecases/search_notes.dart';
import 'package:week12_testing/features/notes/presentation/pages/notes_page.dart';
import 'package:week12_testing/features/notes/presentation/providers/notes_providers.dart';
import 'package:week12_testing/features/notes/presentation/widgets/note_tile.dart';

import 'fakes.dart';

Note _note(int i) => Note(
  id: i,
  title: 'Catatan $i',
  body: 'Isi catatan $i',
  updatedAt: DateTime(2026, 10, 1).add(Duration(minutes: i)),
  dirty: i.isEven,
);

void main() {
  group('PerformanceSummary', () {
    test('menghitung rata-rata, P95, worst, dan jank dari durasi mentah', () {
      final summary = PerformanceSummary.fromDurations(
        buildSamples: [
          for (var i = 0; i < 20; i++) Duration(milliseconds: i + 1),
        ],
        rasterSamples: List.filled(20, const Duration(milliseconds: 1)),
      );

      expect(summary.totalFrames, 20);
      // Total per frame = build + 1 ms raster -> 2..21 ms.
      expect(summary.worstMs, 21);
      // P95 dari 20 sampel: indeks ceil(20*0.95)-1 = 18 -> nilai 20 ms.
      expect(summary.p95Ms, 20);
      expect(summary.avgBuildMs, closeTo(10.5, 0.001));
      expect(summary.avgRasterMs, 1);
      // Frame > 16,67 ms: total 17..21 -> 5 frame.
      expect(summary.jankFrames, 5);
    });

    test('sampel kosong menghasilkan ringkasan nol (tanpa crash)', () {
      final summary = PerformanceSummary.fromDurations(
        buildSamples: const [],
        rasterSamples: const [],
      );
      expect(summary.totalFrames, 0);
      expect(summary.jankPercent, 0);
    });
  });

  testWidgets('NoteTile membungkus konten dengan RepaintBoundary', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NoteTile(note: _note(1))),
      ),
    );

    // Material/MaterialApp menambah RepaintBoundary internal, jadi
    // verifikasi dengan memfilter yang child-nya ListTile.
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

  test('benchmark: SearchNotes asli memfilter 10.000 catatan < 50 ms', () {
    // Pakai use case domain asli (bukan salinan) supaya regresi di kode
    // produksi benar-benar tertangkap test ini.
    const searchNotes = SearchNotes();
    final bigList = List.generate(10000, _note);

    final stopwatch = Stopwatch()..start();
    final filtered = searchNotes(bigList, 'catatan 999');
    stopwatch.stop();

    expect(
      stopwatch.elapsedMilliseconds,
      lessThan(50),
      reason: 'filter harus O(n) dan cepat',
    );
    expect(filtered.map((n) => n.id), contains(999));
  });

  testWidgets(
    'lazy loading: hanya sebagian kecil dari 200 tile yang dibangun',
    (tester) async {
      final notes = List.generate(200, _note);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView.builder(
              itemCount: notes.length,
              itemBuilder: (context, index) => NoteTile(note: notes[index]),
            ),
          ),
        ),
      );

      // Viewport uji 800x600: hanya tile yang terlihat (+ cache) yang
      // ada di pohon widget — jauh lebih sedikit dari 200.
      final built = tester.widgetList(find.byType(NoteTile)).length;
      expect(built, greaterThan(0));
      expect(built, lessThan(20), reason: 'ListView.builder harus lazy');

      // Scroll sampai catatan terakhir terlihat: proves ujung daftar
      // bisa dicapai, tapi jumlah tile terpasang tetap kecil
      // (yang lama sudah dibuang dari pohon).
      await tester.scrollUntilVisible(
        find.text('Catatan 199'),
        500,
        scrollable: find.byType(Scrollable),
      );
      await tester.pumpAndSettle();
      expect(find.text('Catatan 199'), findsOneWidget);
      expect(tester.widgetList(find.byType(NoteTile)).length, lessThan(20));
    },
  );

  testWidgets('toggle offline tidak me-rebuild NoteTile di daftar', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        noteRepositoryProvider.overrideWithValue(
          FakeNoteRepository(items: List.generate(9, _note)),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: NotesPage())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NoteTile), findsWidgets);

    // Tangkap daftar widget kotor yang di-rebuild selama toggle.
    final dirtyLog = <String>[];
    final previousDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      if (message != null) dirtyLog.add(message);
    };
    final previousFlag = debugPrintRebuildDirtyWidgets;
    debugPrintRebuildDirtyWidgets = true;

    container.read(forceOfflineProvider.notifier).set(true);
    await tester.pump();
    await tester.pump();

    // Kembalikan sekarang (di dalam body test): verifikasi invariant
    // binding berjalan sebelum tearDown, jadi flag tidak boleh
    // dibiarkan berubah sampai akhir test.
    debugPrintRebuildDirtyWidgets = previousFlag;
    debugPrint = previousDebugPrint;

    final rebuiltTiles = dirtyLog.where((line) => line.contains('NoteTile'));
    expect(
      rebuiltTiles,
      isEmpty,
      reason:
          'Banner offline harus Consumer sendiri; daftar tidak boleh ikut '
          'rebuild. Log kotor: $dirtyLog',
    );
  });

  test('benchmark: FakeNoteRepository handle 1000 catatan < 100 ms', () async {
    final repo = FakeNoteRepository(items: List.generate(1000, _note));

    final stopwatch = Stopwatch()..start();
    final result = await repo.fetchNotes();
    stopwatch.stop();

    expect(stopwatch.elapsedMilliseconds, lessThan(100));
    expect(result.notes.length, 1000);
    expect(result.failure, isNull);
  });
}
