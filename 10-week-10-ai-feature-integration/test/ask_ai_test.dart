import 'package:flutter_test/flutter_test.dart';
import 'package:week10_ai_chat/core/failures.dart';
import 'package:week10_ai_chat/features/ai/domain/repositories/ai_repository.dart';
import 'package:week10_ai_chat/features/ai/domain/usecases/ask_ai.dart';

class FakeAiRepository implements AiRepository {
  FakeAiRepository({this.shouldFail = false, this.responseText});

  final bool shouldFail;
  final String? responseText;
  int callCount = 0;
  String? lastQuestion;

  @override
  Future<({String? text, Failure? failure})> ask(String question) async {
    callCount++;
    lastQuestion = question;
    if (shouldFail) {
      return (text: null, failure: const NetworkFailure('jaringan mati'));
    }
    return (text: responseText, failure: null);
  }
}

void main() {
  group('AskAi use case', () {
    test(
      'pertanyaan kosong langsung ValidationFailure tanpa panggil repository',
      () async {
        final repo = FakeAiRepository(responseText: 'jawaban');
        final usecase = AskAi(repo);

        final result = await usecase.call('   ');

        expect(result.failure, isA<ValidationFailure>());
        expect(result.text, isNull);
        expect(repo.callCount, 0);
      },
    );

    test('pertanyaan valid dilemparkan ke repository', () async {
      final repo = FakeAiRepository(responseText: 'Ini jawaban AI.');
      final usecase = AskAi(repo);

      final result = await usecase.call('Apa itu Flutter?');

      expect(result.text, 'Ini jawaban AI.');
      expect(result.failure, isNull);
      expect(repo.callCount, 1);
      expect(repo.lastQuestion, 'Apa itu Flutter?');
    });

    test('gagal repository dipropagasi sebagai failure', () async {
      final repo = FakeAiRepository(shouldFail: true);
      final usecase = AskAi(repo);

      final result = await usecase.call('Halo?');

      expect(result.text, isNull);
      expect(result.failure, isA<NetworkFailure>());
    });
  });
}
