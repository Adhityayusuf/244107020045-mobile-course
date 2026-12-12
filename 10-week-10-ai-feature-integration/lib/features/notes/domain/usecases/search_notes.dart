import '../entities/note.dart';

/// Aturan pencarian catatan — murni Dart: tanpa import Flutter, SQLite,
/// maupun Dio (Dependency Rule Minggu 7 tetap terjaga).
class SearchNotes {
  const SearchNotes();

  /// Menyaring [notes] agar judul atau isinya mengandung [query].
  /// Query dinormalisasi dulu (trim + huruf kecil) supaya pencarian
  /// tidak peka huruf besar/kecil dan tidak gagal karena spasi.
  List<Note> call(List<Note> notes, String query) {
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
