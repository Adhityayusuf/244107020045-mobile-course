import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/failures.dart';
import '../../../ai/domain/repositories/ai_repository.dart';

/// Implementasi repository AI lewat Google Gemini API + Dio.
///
/// API key dibaca dari `flutter_secure_storage` (tidak pernah ada di kode
/// sumber, log, atau screenshot). Endpoint: Gemini `generateContent`.
class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl({required this.dio, required this.storage});

  final Dio dio;
  final FlutterSecureStorage storage;

  static const _apiKeyKey = 'ai_api_key';
  static const _model = 'gemini-1.5-flash';
  static const _systemPrompt =
      'Kamu asisten kampus ramah dan ringkas. Jawab dalam Bahasa Indonesia, '
      'maksimal 3 kalimat, gunakan bahasa yang mudah dipahami mahasiswa. '
      'Jangan memberikan data pribadi atau rahasia.';

  /// Baca API key dari secure storage.
  Future<String?> _readApiKey() async => await storage.read(key: _apiKeyKey);

  @override
  Future<({String? text, Failure? failure})> ask(String question) async {
    final apiKey = await _readApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      return (
        text: null,
        failure: const NetworkFailure(
          'API key AI belum diatur. Buka Pengaturan dan masukkan API key Gemini terlebih dahulu.',
        ),
      );
    }

    try {
      final response = await dio.post(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$apiKey',
        data: jsonEncode({
          'systemInstruction': {
            'parts': [
              {'text': _systemPrompt},
            ],
          },
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': question},
              ],
            },
          ],
          'generationConfig': {'temperature': 0.7, 'maxOutputTokens': 512},
        }),
        options: Options(headers: {'Content-Type': 'application/json'}),
      );

      if (response.statusCode != 200) {
        return (
          text: null,
          failure: NetworkFailure(
            'Layanan AI error (HTTP ${response.statusCode}). Coba lagi nanti.',
          ),
        );
      }

      final data = response.data as Map<String, dynamic>;
      final candidates = data['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        return (
          text: null,
          failure: const NetworkFailure(
            'AI tidak memberikan respons. Coba pertanyaan lain.',
          ),
        );
      }

      final content = candidates[0]['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      if (parts == null || parts.isEmpty) {
        return (
          text: null,
          failure: const NetworkFailure(
            'Respons AI tidak dapat dibaca. Coba lagi nanti.',
          ),
        );
      }

      final text = parts[0]['text'] as String?;
      if (text == null || text.isEmpty) {
        return (
          text: null,
          failure: const NetworkFailure('Respons AI kosong. Coba lagi nanti.'),
        );
      }

      return (text: text, failure: null);
    } on DioException catch (e) {
      return (
        text: null,
        failure: NetworkFailure(
          'Tidak dapat menghubungi layanan AI: ${_riendlyDioMessage(e)}',
        ),
      );
    } catch (e) {
      return (text: null, failure: NetworkFailure('Terjadi kesalahan: $e'));
    }
  }

  /// Simpan API key ke secure storage.
  Future<void> saveApiKey(String key) async {
    await storage.write(key: _apiKeyKey, value: key.trim());
  }

  /// Hapus API key dari secure storage.
  Future<void> clearApiKey() async => await storage.delete(key: _apiKeyKey);

  /// Pesan Dio yang ramah pengguna (tanpa detail teknis bocor).
  String _riendlyDioMessage(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'koneksi ke AI terlalu lama.';
      case DioExceptionType.connectionError:
        return 'periksa koneksi internet.';
      case DioExceptionType.badResponse:
        return 'layanan AI menolak permintaan.';
      case DioExceptionType.cancel:
        return 'permintaan dibatalkan.';
      default:
        return 'terjadi kesalahan jaringan.';
    }
  }
}
