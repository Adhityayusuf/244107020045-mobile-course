import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing/features/notes/domain/entities/note.dart';
import 'package:week12_testing/features/notes/presentation/pages/notes_page.dart';
import 'package:week12_testing/features/notes/presentation/providers/notes_providers.dart';

import 'fakes.dart';

void main() {
  final notes = List.generate(
    4,
    (i) => Note(
      id: i + 1,
      title: 'Judul catatan ${i + 1}',
      body: 'Isi ringkas catatan ${i + 1} yang tersimpan di SQLite.',
      updatedAt: DateTime(2026, 10, 10).subtract(Duration(minutes: i)),
      dirty: i < 2,
    ),
  );

  Widget harness() {
    return ProviderScope(
      overrides: [
        noteRepositoryProvider.overrideWithValue(
          FakeNoteRepository(items: notes),
        ),
      ],
      child: const MaterialApp(home: Scaffold(body: NotesPage())),
    );
  }

  testWidgets('kolom pencarian tampil di atas daftar catatan', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('search-field')), findsOneWidget);
    expect(find.text('Judul catatan 1'), findsOneWidget);
    expect(find.text('Judul catatan 4'), findsOneWidget);
  });

  testWidgets('ketikan menyaring daftar lewat aturan domain', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('search-field')), 'catatan 3');
    await tester.pump();

    expect(find.text('Judul catatan 3'), findsOneWidget);
    expect(find.text('Judul catatan 1'), findsNothing);
    expect(find.text('Judul catatan 2'), findsNothing);
  });

  testWidgets('query tanpa hasil menampilkan empty state dan bisa direset', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('search-field')),
      'zzz-tak-ada',
    );
    await tester.pump();

    expect(find.byKey(const Key('reset-search')), findsOneWidget);
    expect(find.textContaining('Tidak ada catatan cocok'), findsOneWidget);

    await tester.tap(find.byKey(const Key('reset-search')));
    await tester.pump();

    expect(find.text('Judul catatan 1'), findsOneWidget);
    expect(find.byKey(const Key('reset-search')), findsNothing);
  });
}
