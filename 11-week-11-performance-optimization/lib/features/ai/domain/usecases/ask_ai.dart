import '../repositories/ai_repository.dart';
import '../../../../core/failures.dart';

/// Use case obrolan AI: koordinasi antara notifier dan repository.
class AskAi {
  const AskAi(this._repository);
  final AiRepository _repository;

  /// Mengirim [question] ke AI dan mengembalikan respons.
  /// Query kosong langsung menghasilkan ValidationFailure.
  Future<({String? text, Failure? failure})> call(String question) {
    final clean = question.trim();
    if (clean.isEmpty) {
      return Future.value((
        text: null,
        failure: const ValidationFailure('Ketik pertanyaan terlebih dahulu.'),
      ));
    }
    return _repository.ask(clean);
  }
}
