import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import '../../../../core/performance_metrics.dart';
import '../../../notes/domain/entities/note.dart';
import '../../../notes/presentation/widgets/note_tile.dart';

/// Halaman benchmark internal Week 11 (bukan pengganti DevTools).
///
/// Skenario dibuat tetap supaya before/after bisa dibandingkan:
/// 300 catatan dirender dengan `ListView.builder` + `NoteTile` yang sama
/// seperti halaman daftar, lalu di-scroll otomatis selama ±4,5 detik
/// sementara `FrameTiming` direkam. Hasilnya ditampilkan sebagai angka
/// (total frame, jank, rata-rata, P95, worst, build, raster).
class PerformanceBenchmarkPage extends StatefulWidget {
  const PerformanceBenchmarkPage({super.key});

  @override
  State<PerformanceBenchmarkPage> createState() =>
      _PerformanceBenchmarkPageState();
}

class _PerformanceBenchmarkPageState extends State<PerformanceBenchmarkPage> {
  static const _itemCount = 300;
  static const _runDuration = Duration(milliseconds: 4500);

  final _scrollController = ScrollController();
  final _recorder = FrameTimingRecorder();
  Timer? _scrollTimer;
  PerformanceSummary? _summary;
  bool _running = true;

  late final List<Note> _notes = List.generate(
    _itemCount,
    (i) => Note(
      id: i + 1,
      title: 'Catatan benchmark $i',
      body: 'Isi catatan benchmark ke-$i untuk pengukuran frame.',
      updatedAt: DateTime(2026, 10, 12).subtract(Duration(minutes: i)),
      dirty: i.isEven,
    ),
  );

  void _onTimings(List<FrameTiming> timings) => _recorder.addAll(timings);

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startRun());
  }

  void _startRun() {
    if (!mounted) return;
    var direction = 1.0;
    _scrollTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || !_scrollController.hasClients) return;
      final pos = _scrollController.position;
      var next = pos.pixels + 250 * direction;
      if (next >= pos.maxScrollExtent) {
        next = pos.maxScrollExtent;
        direction = -1;
      } else if (next <= 0) {
        next = 0;
        direction = 1;
      }
      _scrollController.jumpTo(next);
    });
    Future<void>.delayed(_runDuration, _finishRun);
  }

  void _finishRun() {
    _scrollTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _summary = _recorder.summary;
      _running = false;
    });
    final s = _summary!;
    // Log benchmark hanya untuk debug; build release tidak mencetak log.
    if (kDebugMode) {
      debugPrint(
        'BENCHMARK frames=${s.totalFrames} jank=${s.jankFrames} '
        'avg=${s.avgTotalMs.toStringAsFixed(2)} p95=${s.p95Ms.toStringAsFixed(2)} '
        'worst=${s.worstMs.toStringAsFixed(2)} build=${s.avgBuildMs.toStringAsFixed(2)} '
        'raster=${s.avgRasterMs.toStringAsFixed(2)}',
      );
    }
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _scrollTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    return Scaffold(
      appBar: AppBar(title: const Text('Benchmark Performa')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              itemCount: _notes.length,
              itemBuilder: (context, index) => NoteTile(note: _notes[index]),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Text(
              _running || summary == null
                  ? 'Mengukur frame… 300 catatan, scroll otomatis.'
                  : 'Total frame: ${summary.totalFrames} · '
                        'Jank (>16,67 ms): ${summary.jankFrames} '
                        '(${summary.jankPercent.toStringAsFixed(1)}%)\n'
                        'Rata-rata: ${summary.avgTotalMs.toStringAsFixed(2)} ms · '
                        'P95: ${summary.p95Ms.toStringAsFixed(2)} ms · '
                        'Worst: ${summary.worstMs.toStringAsFixed(2)} ms\n'
                        'Build rata-rata: ${summary.avgBuildMs.toStringAsFixed(2)} ms · '
                        'Raster rata-rata: ${summary.avgRasterMs.toStringAsFixed(2)} ms',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
