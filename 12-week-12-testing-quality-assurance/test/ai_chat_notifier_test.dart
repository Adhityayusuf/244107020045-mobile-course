import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:week12_testing/core/failures.dart';
import 'package:week12_testing/features/ai/domain/repositories/ai_repository.dart';
import 'package:week12_testing/features/ai/presentation/providers/ai_providers.dart';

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
  group('AiChatNotifier', () {
    test('mengirim pertanyaan menambahkan pesan user lalu assistant', () async {
      final repo = FakeAiRepository(responseText: 'Ini balasan AI.');
      final container = ProviderContainer(
        overrides: [aiRepositoryProvider.overrideWithValue(repo)],
      );

      await container.read(aiChatProvider.notifier).send('Halo AI');

      final state = container.read(aiChatProvider);
      expect(state.messages.length, 2);
      expect(state.messages[0].role, 'user');
      expect(state.messages[0].text, 'Halo AI');
      expect(state.messages[1].role, 'assistant');
      expect(state.messages[1].text, 'Ini balasan AI.');
      expect(state.isLoading, false);
      expect(state.error, isNull);
    });

    test('pertanyaan kosong tidak menambahkan pesan', () async {
      final repo = FakeAiRepository(responseText: 'x');
      final container = ProviderContainer(
        overrides: [aiRepositoryProvider.overrideWithValue(repo)],
      );

      await container.read(aiChatProvider.notifier).send('   ');

      expect(container.read(aiChatProvider).messages, isEmpty);
    });

    test(
      'gagal AI menampilkan error dan tidak menambahkan assistant',
      () async {
        final repo = FakeAiRepository(shouldFail: true);
        final container = ProviderContainer(
          overrides: [aiRepositoryProvider.overrideWithValue(repo)],
        );

        await container.read(aiChatProvider.notifier).send('Apa kabar?');

        final state = container.read(aiChatProvider);
        expect(state.messages.length, 1);
        expect(state.messages[0].role, 'user');
        expect(state.isLoading, false);
        expect(state.error, 'jaringan mati');
      },
    );

    test('clearChat mengosongkan daftar pesan', () async {
      final repo = FakeAiRepository(responseText: 'balasan');
      final container = ProviderContainer(
        overrides: [aiRepositoryProvider.overrideWithValue(repo)],
      );

      await container.read(aiChatProvider.notifier).send('Halo');
      container.read(aiChatProvider.notifier).clearChat();

      expect(container.read(aiChatProvider).messages, isEmpty);
    });
  });
}
