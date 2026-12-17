import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

/// Base URL dapat ditimpa saat build/run untuk menguji skenario error:
/// flutter run --dart-define=API_BASE_URL=https://localhost:9/
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://jsonplaceholder.typicode.com',
);

/// Seluruh konfigurasi jaringan Dio terpusat di satu tempat.
///
/// Log hanya aktif saat debug (default mengikuti [kDebugMode]) dan tidak
/// pernah mencetak header, body, maupun detail error. Build release tidak
/// memasang interceptor log sama sekali.
Dio createDio({String baseUrl = apiBaseUrl, bool? enableLogging}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'Accept': 'application/json'},
    ),
  );
  final logEnabled = enableLogging ?? kDebugMode;
  if (logEnabled) {
    dio.interceptors.add(
      LogInterceptor(
        requestHeader: false,
        requestBody: false,
        responseHeader: false,
        responseBody: false,
        error: false,
      ),
    );
  }
  return dio;
}
