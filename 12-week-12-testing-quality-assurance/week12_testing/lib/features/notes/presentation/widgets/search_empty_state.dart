import 'package:material_ui/material_ui.dart';

/// Empty state khusus pencarian: berbeda dengan "belum ada catatan".
/// Muncul ketika daftar berisi catatan tapi tidak ada yang cocok
/// dengan kata kunci.
class SearchEmptyState extends StatelessWidget {
  const SearchEmptyState({
    super.key,
    required this.query,
    required this.onReset,
  });

  final String query;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 48),
            const SizedBox(height: 8),
            Text(
              'Tidak ada catatan cocok dengan "$query".',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              key: const Key('reset-search'),
              onPressed: onReset,
              child: const Text('Reset pencarian'),
            ),
          ],
        ),
      ),
    );
  }
}
