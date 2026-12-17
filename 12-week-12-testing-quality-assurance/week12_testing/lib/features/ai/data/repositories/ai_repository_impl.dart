import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/failures.dart';
import '../../../../core/security/api_key_store.dart';
import '../../../ai/domain/repositories/ai_repository.dart';

/// Implementasi repository AI lewat Google Gemini API + Dio.
///
/// API key dibaca dari [ApiKeyStore] (secure storage), dikirim lewat header
/// `x-goog-api-key` agar tidak muncul di URL/query string yang bisa tercatat
/// di log proxy atau riwayat jaringan. Endpoint: Gemini `generateContent`.
class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl({required this.dio, required this.apiKeyStore});

  final Dio dio;
  final ApiKeyStore apiKeyStore;

  static const _model = 'gemini-1.5-flash';
  static const _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent';
  static const _systemPrompt =
      'Kamu asisten kampus ramah dan ringkas. Jawab dalam Bahasa Indonesia, '
      'maksimal 3 kalimat, gunakan bahasa yang mudah dipahami mahasiswa. '
      'Jangan memberikan data pribadi atau rahasia.';

  @override
  Future<({String? text, Failure? failure})> ask(String question) async {
    final String? apiKey;
    try {
      apiKey = await apiKeyStore.read();
    } catch (_) {
      return (
        text: null,
        failure: const LocalFailure(
          'API key tidak dapat dibaca dari secure storage. Buka Pengaturan dan simpan ulang API key.',
        ),
      );
    }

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
        _endpoint,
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
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
        ),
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
          'Tidak dapat menghubungi layanan AI: ${_friendlyDioMessage(e)}',
        ),
      );
    } catch (_) {
      // Jangan pernah meneruskan pesan exception mentah ke UI/log pengguna:
      // bisa memuat detail respons atau data permintaan.
      return (
        text: null,
        failure: const NetworkFailure(
          'Terjadi kesalahan pada layanan AI. Coba lagi nanti.',
        ),
      );
    }
  }

  /// Simpan API key ke secure storage.
  Future<void> saveApiKey(String key) => apiKeyStore.save(key);

  /// Hapus API key dari secure storage.
  Future<void> clearApiKey() => apiKeyStore.clear();

  /// Pesan Dio yang ramah pengguna (tanpa detail teknis bocor).
  String _friendlyDioMessage(DioException e) {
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
