import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Status koneksi layanan monitoring setelah inisialisasi.
enum MonitoringStatus { belumDijalankan, terhubung, tanpaKonfigurasi }

/// Lapisan monitoring rilis beta: Crashlytics + Analytics saat proyek
/// Firebase sudah dikonfigurasi, dan pencatatan lokal saat belum.
///
/// Minggu 14 meminta error handler dipasang setelah
/// `Firebase.initializeApp()`. Karena belum ada proyek Firebase
/// (`flutterfire configure` butuh akun Google), inisialisasi dipanggil
/// dengan aman: bila gagal, handler tetap terpasang namun mencatat ke
/// log lokal supaya aplikasi tetap jalan dan keterbatasannya terlihat.
class Monitoring {
  Monitoring._();

  static MonitoringStatus status = MonitoringStatus.belumDijalankan;

  /// Pesan singkat tentang kondisi terakhir (tanpa data sensitif).
  static String statusInfo = 'Belum dijalankan';

  /// Log lokal cadangan ketika Firebase belum terkonfigurasi.
  /// Hanya berisi pesan error umum, tidak ada token/email/pengguna.
  static final List<String> localLog = [];

  static const int _maxLocalLog = 50;

  static bool get firebaseReady => status == MonitoringStatus.terhubung;

  /// Cetak ke konsol hanya saat debug. Build release tidak menghasilkan log.
  static void _log(String message) {
    if (kDebugMode) debugPrint(message);
  }

  /// Pasang error handler (jobsheet bagian Crashlytics) lalu coba
  /// hubungkan Firebase. Tidak pernah melempar: kegagalan konfigurasi
  /// dicatat dan aplikasi tetap berjalan.
  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      status = MonitoringStatus.terhubung;
      statusInfo = 'Crashlytics + Analytics aktif';
      _log('[monitoring] Firebase terhubung');
    } catch (error) {
      status = MonitoringStatus.tanpaKonfigurasi;
      statusInfo = 'Firebase belum dikonfigurasi (log lokal aktif)';
      _recordLocal('init', error);
      // Handler tetap dipasang supaya crash tidak diam-diam hilang:
      // dicatat ke log lokal, lalu ditampilkan seperti biasa.
      FlutterError.onError = (details) {
        _recordLocal('flutter-error', details.exception);
        FlutterError.presentError(details);
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        _recordLocal('uncaught', error);
        return true;
      };
      // Cukup tipe error; pesan mentah bisa memuat detail konfigurasi.
      _log('[monitoring] Firebase belum dikonfigurasi: ${error.runtimeType}');
    }
  }

  /// Mencatat event analitik non-sensitif `beta_feedback_sent`.
  ///
  /// Arti: pengguna menekan tombol "Kirim umpan balik beta" di
  /// Pengaturan. Parameter hanya berisi nama layar, tanpa isi
  /// formulir, email, token, maupun identitas pengguna.
  static Future<void> logBetaFeedbackSent() async {
    if (firebaseReady) {
      await FirebaseAnalytics.instance.logEvent(
        name: 'beta_feedback_sent',
        parameters: {'screen_name': 'settings'},
      );
      _log('[monitoring] event beta_feedback_sent terkirim');
      return;
    }
    _recordLocal('event', 'beta_feedback_sent (screen_name=settings)');
    _log('[monitoring] event beta_feedback_sent dicatat lokal');
  }

  static void _recordLocal(String kind, Object error) {
    // Sengaja hanya menyimpan `runtimeType`: jangan pernah menaruh pesan
    // exception atau stack trace mentah yang bisa memuat path/data
    // pribadi di log yang ikut didokumentasikan.
    final message = '$kind: ${error.runtimeType}';
    localLog.add(message);
    if (localLog.length > _maxLocalLog) localLog.removeAt(0);
  }
}
