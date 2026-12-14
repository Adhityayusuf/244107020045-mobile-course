import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/notes_providers.dart';
import '../../../../data/providers.dart';
import '../../domain/entities/note.dart';
import '../widgets/note_tile.dart';
import '../widgets/search_empty_state.dart';

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key, this.autoOpenAdd = false});

  /// Khusus screenshot demo (`?demo=add-note`): langsung buka dialog tambah.
  final bool autoOpenAdd;

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    // Query awal bisa sudah terisi lewat demo (?demo=search-match),
    // jadi controller dibangun dari nilai provider saat halaman dibuat.
    _searchCtrl = TextEditingController(text: ref.read(searchQueryProvider));
    if (widget.autoOpenAdd) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openAddDialog());
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    ref.read(searchQueryProvider.notifier).set(value);
  }

  void _resetSearch() {
    _searchCtrl.clear();
    ref.read(searchQueryProvider.notifier).clear();
  }

  Future<void> _openAddDialog() async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Catatan baru'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Judul'),
                  onSubmitted: (_) => FocusScope.of(dialogContext).nextFocus(),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Isi (opsional)',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) return;
                  ref
                      .read(notesProvider.notifier)
                      .add(title: title, body: bodyCtrl.text.trim());
                  Navigator.of(dialogContext).pop();
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      );
    } finally {
      // Langkah 5 (memory): controller dialog wajib dibuang setelah
      // dialog tutup, kalau tidak ia menumpuk tiap kali dialog dibuka.
      titleCtrl.dispose();
      bodyCtrl.dispose();
    }
  }

  void _openNote(Note note) {
    context.push('/note/${note.id ?? 0}', extra: note);
  }

  void _removeNote(Note note) {
    ref.read(notesProvider.notifier).remove(note.id!);
  }

  Future<void> _sync() async {
    final notifier = ref.read(notesProvider.notifier);
    final synced = await notifier.sync();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          synced == 0
              ? 'Semua catatan sudah tersinkron.'
              : '$synced catatan tersinkron.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Optimasi Week 11: halaman hanya menonton `notesProvider`.
    // Banner offline, kolom cari, sync bar, dan daftar masing-masing
    // adalah Consumer scoped yang menonton providernya sendiri,
    // jadi perubahan kecil (toggle offline, ketikan, dirtyCount)
    // tidak lagi me-rebuild seluruh halaman termasuk daftar.
    final notesAsync = ref.watch(notesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catatan Offline'),
        actions: [
          IconButton(
            icon: const Icon(Icons.speed_outlined),
            tooltip: 'Benchmark performa',
            onPressed: () => context.push('/performance'),
          ),
          IconButton(
            icon: const Icon(Icons.cloud_outlined),
            tooltip: 'Data API',
            onPressed: () => context.go('/posts'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Pengaturan',
            onPressed: () => context.go('/settings'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddDialog,
        child: const Icon(Icons.add),
      ),
      body: notesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Gagal memuat catatan: $err'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(notesProvider),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
        data: (notes) {
          if (notes.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.sticky_note_2_outlined, size: 48),
                  SizedBox(height: 8),
                  Text('Belum ada catatan.'),
                ],
              ),
            );
          }
          return Column(
            children: [
              const _OfflineBanner(),
              _SearchField(
                controller: _searchCtrl,
                onChanged: _onSearchChanged,
                onReset: _resetSearch,
              ),
              _SyncBar(onSync: _sync),
              Expanded(
                child: _NotesList(
                  onOpen: _openNote,
                  onRemove: _removeNote,
                  onResetSearch: _resetSearch,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Banner mode offline — satu-satunya yang menonton `forceOfflineProvider`
/// di halaman ini. Toggle offline tidak lagi menyentuh daftar.
class _OfflineBanner extends ConsumerWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(forceOfflineProvider);
    if (!offline) return const SizedBox.shrink();
    final color = Theme.of(context).colorScheme.tertiary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: color.withValues(alpha: 0.12),
      child: Row(
        children: [
          Icon(Icons.wifi_off, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            'Mode offline · data dari SQLite lokal',
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }
}

/// Kolom pencarian — menonton `searchQueryProvider` hanya untuk
/// menampilkan tombol clear (select boolean), bukan seluruh halaman.
class _SearchField extends ConsumerWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onReset,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasQuery = ref.watch(searchQueryProvider.select((q) => q.isNotEmpty));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: TextField(
        key: const Key('search-field'),
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: 'Cari judul atau isi catatan…',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: hasQuery
              ? IconButton(
                  key: const Key('clear-search'),
                  icon: const Icon(Icons.clear),
                  onPressed: onReset,
                )
              : null,
          isDense: true,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}

/// Bar sinkronisasi — menonton `dirtyCountProvider` lewat `select`,
/// jadi hanya rebuild saat jumlah yang belum tersinkron berubah.
class _SyncBar extends ConsumerWidget {
  const _SyncBar({required this.onSync});

  final VoidCallback onSync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dirtyCount = ref.watch(
      dirtyCountProvider.select((p) => p.value ?? 0),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Text(
            dirtyCount == 0
                ? 'Semua catatan tersinkron'
                : '$dirtyCount belum tersinkron',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const Spacer(),
          FilledButton.tonalIcon(
            onPressed: onSync,
            icon: const Icon(Icons.sync, size: 18),
            label: const Text('Sync'),
          ),
        ],
      ),
    );
  }
}

/// Daftar catatan — satu-satunya Consumer yang menonton hasil filter.
/// `ListView.builder` membuat item hanya untuk viewport (lazy), dan
/// callback item adalah tear-off method di halaman, bukan closure
/// inline baru di build.
class _NotesList extends ConsumerWidget {
  const _NotesList({
    required this.onOpen,
    required this.onRemove,
    required this.onResetSearch,
  });

  final void Function(Note note) onOpen;
  final void Function(Note note) onRemove;
  final VoidCallback onResetSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(searchQueryProvider);
    final filtered = ref.watch(filteredNotesProvider);
    if (filtered.isEmpty) {
      return SearchEmptyState(query: query, onReset: onResetSearch);
    }
    return ListView.builder(
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final note = filtered[index];
        return Dismissible(
          key: ValueKey(note.id ?? index),
          direction: DismissDirection.endToStart,
          onDismissed: (_) => onRemove(note),
          child: NoteTile(note: note, onTap: () => onOpen(note)),
        );
      },
    );
  }
}
