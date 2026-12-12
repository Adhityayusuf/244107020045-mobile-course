import '../../../../core/failures.dart';

/// Kontrak repository AI: murni Dart, tanpa Flutter/Dio/HTTP.
abstract class AiRepository {
  /// Mengirim pertanyaan ke AI dan mengembalikan respons teks.
  ///
  /// Gagal bila API key belum diatur, jaringan mati, atau respons API
  /// tidak valid. Kegagalan dibungkus [Failure] agar UI tidak menerima
  /// exception mentah.
  Future<({String? text, Failure? failure})> ask(String question);
}
