import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/format.dart';
import '../../../../data/providers.dart';
import '../../../notes/domain/entities/note.dart';

/// Halaman demo rebuild Week 11.
///
/// Menampilkan 9 tile + toggle offline yang dipicu otomatis setelah
/// 1,2 detik. Panel bawah mencatat berapa tile yang dibangun ulang.
///
/// [isolate] = false → pola LAMA: seluruh Column menonton provider
///             → semua tile ikut rebuild saat toggle.
/// [isolate] = true  → pola BARU: hanya _IsolatedBanner Consumer
///             → 0 tile ikut rebuild saat toggle.
class RebuildDemoPage extends StatefulWidget {
  const RebuildDemoPage({super.key, required this.isolate});

  final bool isolate;

  @override
  State<RebuildDemoPage> createState() => _RebuildDemoPageState();
}

class _RebuildDemoPageState extends State<RebuildDemoPage> {
  final _rebuildCount = ValueNotifier<int>(0);
  final _toggled = ValueNotifier<bool>(false);
  Timer? _autoTimer;

  static final _notes = List.generate(
    9,
    (i) => Note(
      id: i + 1,
      title: 'Catatan ${i + 1}',
      body: 'Isi catatan ${i + 1}.',
      updatedAt: DateTime(2026, 10, 12).subtract(Duration(minutes: i)),
      dirty: i.isEven,
    ),
  );

  @override
  void initState() {
    super.initState();
    _autoTimer = Timer(const Duration(milliseconds: 1200), _doToggle);
  }

  void _doToggle() {
    if (!mounted) return;
    _rebuildCount.value = 0;
    // Hanya ubah ValueNotifier — tidak ada setState di sini,
    // sehingga tree widget tidak di-rebuild oleh parent.
    _toggled.value = true;
    ProviderScope.containerOf(context)
        .read(forceOfflineProvider.notifier)
        .set(true);
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _rebuildCount.dispose();
    _toggled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isolate ? 'Sesudah Optimasi' : 'Sebelum Optimasi'),
        backgroundColor: widget.isolate
            ? Colors.green.shade700
            : Colors.red.shade700,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          widget.isolate
              ? _IsolatedList(notes: _notes, rebuildNotifier: _rebuildCount)
              : _CoupledList(notes: _notes, rebuildNotifier: _rebuildCount),
          _ResultPanel(
            toggled: _toggled,
            isolate: widget.isolate,
            rebuildCount: _rebuildCount,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pola LAMA: seluruh Column (termasuk tiap tile) ikut rebuild saat toggle.
// ---------------------------------------------------------------------------
class _CoupledList extends ConsumerWidget {
  const _CoupledList({required this.notes, required this.rebuildNotifier});

  final List<Note> notes;
  final ValueNotifier<int> rebuildNotifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(forceOfflineProvider);
    return Expanded(
      child: Column(
        children: [
          if (offline)
            Container(
              width: double.infinity,
              color: Colors.orange.shade100,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: const Row(
                children: [
                  Icon(Icons.wifi_off, size: 16, color: Colors.orange),
                  SizedBox(width: 6),
                  Text('Mode offline', style: TextStyle(fontSize: 13)),
                ],
              ),
            ),
          Expanded(
            child: ListView(
              children: [
                for (final n in notes)
                  _TrackedTile(note: n, rebuildNotifier: rebuildNotifier),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pola BARU: hanya _IsolatedBanner yang menonton provider. ListView
// dan tile tidak tahu toggle berubah → 0 rebuild.
// ---------------------------------------------------------------------------
class _IsolatedList extends StatelessWidget {
  const _IsolatedList({required this.notes, required this.rebuildNotifier});

  final List<Note> notes;
  final ValueNotifier<int> rebuildNotifier;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          const _IsolatedBanner(),
          Expanded(
            child: ListView(
              children: [
                for (final n in notes)
                  _TrackedTile(note: n, rebuildNotifier: rebuildNotifier),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IsolatedBanner extends ConsumerWidget {
  const _IsolatedBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(forceOfflineProvider);
    if (!offline) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: Colors.orange.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: const Row(
        children: [
          Icon(Icons.wifi_off, size: 16, color: Colors.orange),
          SizedBox(width: 6),
          Text('Mode offline', style: TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tile yang menghitung berapa kali di-build.
// ---------------------------------------------------------------------------
class _TrackedTile extends StatelessWidget {
  const _TrackedTile({required this.note, required this.rebuildNotifier});

  final Note note;
  final ValueNotifier<int> rebuildNotifier;

  @override
  Widget build(BuildContext context) {
    Future.microtask(() => rebuildNotifier.value++);
    return ListTile(
      dense: true,
      leading: const Icon(Icons.sticky_note_2_outlined, size: 20),
      title: Text(note.title, style: const TextStyle(fontSize: 14)),
      subtitle: Text(
        formatNoteTime(note.updatedAt),
        style: const TextStyle(fontSize: 12),
      ),
      trailing: note.dirty
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.purple.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.purple.shade200),
              ),
              child: Text(
                'draft',
                style: TextStyle(fontSize: 11, color: Colors.purple.shade700),
              ),
            )
          : null,
    );
  }
}

// ---------------------------------------------------------------------------
// Panel hasil di bawah — mendengarkan kedua ValueNotifier tanpa setState.
// ---------------------------------------------------------------------------
class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.toggled,
    required this.isolate,
    required this.rebuildCount,
  });

  final ValueNotifier<bool> toggled;
  final bool isolate;
  final ValueNotifier<int> rebuildCount;

  @override
  Widget build(BuildContext context) {
    final bg = isolate ? Colors.green.shade50 : Colors.red.shade50;
    final border = isolate ? Colors.green.shade200 : Colors.red.shade200;

    return ValueListenableBuilder<bool>(
      valueListenable: toggled,
      builder: (context, hasToggled, _) {
        return ValueListenableBuilder<int>(
          valueListenable: rebuildCount,
          builder: (context, count, _) {
            final String label;
            if (!hasToggled) {
              label = 'Menunggu toggle offline…';
            } else if (isolate) {
              label = count == 0
                  ? '✅  Tile rebuild saat toggle: 0\n'
                        '    (Consumer scoped — daftar tidak ikut rebuild)'
                  : '⏳  Menghitung… ($count tile terdeteksi)';
            } else {
              label = count > 0
                  ? '❌  Tile rebuild saat toggle: $count\n'
                        '    (Halaman menonton provider → semua tile ikut rebuild)'
                  : '⏳  Menghitung…';
            }
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: border),
              ),
              child: Text(
                label,
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
            );
          },
        );
      },
    );
  }
}
