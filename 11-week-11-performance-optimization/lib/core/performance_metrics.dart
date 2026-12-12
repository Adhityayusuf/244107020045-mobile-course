import 'dart:ui' show FrameTiming;

/// Ringkasan metrik frame untuk satu sesi pengukuran.
///
/// Sengaja dihitung dari daftar durasi mentah (build + raster per frame)
/// supaya bisa diuji unit tanpa perlu mesin render sungguhan.
class PerformanceSummary {
  const PerformanceSummary({
    required this.totalFrames,
    required this.jankFrames,
    required this.avgTotalMs,
    required this.p95Ms,
    required this.worstMs,
    required this.avgBuildMs,
    required this.avgRasterMs,
  });

  /// Frame yang melebihi budget 60 FPS (16,67 ms) dianggap jank.
  static const jankThresholdMs = 16.67;

  factory PerformanceSummary.fromDurations({
    required List<Duration> buildSamples,
    required List<Duration> rasterSamples,
  }) {
    final n = buildSamples.length < rasterSamples.length
        ? buildSamples.length
        : rasterSamples.length;
    if (n == 0) {
      return const PerformanceSummary(
        totalFrames: 0,
        jankFrames: 0,
        avgTotalMs: 0,
        p95Ms: 0,
        worstMs: 0,
        avgBuildMs: 0,
        avgRasterMs: 0,
      );
    }
    final totals = <double>[];
    var buildSum = 0.0;
    var rasterSum = 0.0;
    for (var i = 0; i < n; i++) {
      final b = buildSamples[i].inMicroseconds / 1000;
      final r = rasterSamples[i].inMicroseconds / 1000;
      buildSum += b;
      rasterSum += r;
      totals.add(b + r);
    }
    final sorted = [...totals]..sort();
    final p95Index = (sorted.length * 0.95).ceil() - 1;
    return PerformanceSummary(
      totalFrames: n,
      jankFrames: totals.where((t) => t > jankThresholdMs).length,
      avgTotalMs: totals.reduce((a, b) => a + b) / n,
      p95Ms: sorted[p95Index.clamp(0, sorted.length - 1).toInt()],
      worstMs: sorted.last,
      avgBuildMs: buildSum / n,
      avgRasterMs: rasterSum / n,
    );
  }

  factory PerformanceSummary.fromFrameTimings(Iterable<FrameTiming> samples) {
    final list = samples.toList();
    return PerformanceSummary.fromDurations(
      buildSamples: [for (final s in list) s.buildDuration],
      rasterSamples: [for (final s in list) s.rasterDuration],
    );
  }

  final int totalFrames;
  final int jankFrames;
  final double avgTotalMs;
  final double p95Ms;
  final double worstMs;
  final double avgBuildMs;
  final double avgRasterMs;

  double get jankPercent =>
      totalFrames == 0 ? 0 : jankFrames / totalFrames * 100;
}

/// Penampung FrameTiming yang dikirim `SchedulerBinding.addTimingsCallback`.
class FrameTimingRecorder {
  final List<FrameTiming> samples = [];

  void addAll(Iterable<FrameTiming> timings) => samples.addAll(timings);

  PerformanceSummary get summary =>
      PerformanceSummary.fromFrameTimings(samples);

  void clear() => samples.clear();
}
