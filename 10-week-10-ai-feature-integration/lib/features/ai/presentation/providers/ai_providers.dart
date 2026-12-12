import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../data/providers.dart';
import '../../domain/entities/ai_message.dart';
import '../../domain/repositories/ai_repository.dart';
import '../../domain/usecases/ask_ai.dart';
import '../../data/repositories/ai_repository_impl.dart';

/// Repositori AI: DI terpusat di sini. Implementasi disuntikkan ke use case,
/// use case ke notifier. Widget tidak pernah membuat repository sendiri.
final aiRepositoryProvider = Provider<AiRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return AiRepositoryImpl(dio: dio, storage: const FlutterSecureStorage());
});

final askAiProvider = Provider<AskAi>((ref) {
  return AskAi(ref.watch(aiRepositoryProvider));
});

/// State obrolan AI: daftar pesan + apakah sedang menunggu respons.
class AiChatState {
  const AiChatState({
    this.messages = const <AiMessage>[],
    this.isLoading = false,
    this.error,
  });

  final List<AiMessage> messages;
  final bool isLoading;
  final String? error;

  AiChatState copyWith({
    List<AiMessage>? messages,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AiChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Notifier obrolan AI: hanya mengelola state UI, aturan bisnis ada di use case.
class AiChatNotifier extends Notifier<AiChatState> {
  @override
  AiChatState build() => const AiChatState();

  /// Kirim pertanyaan pengguna, tambahkan pesan user, lalu minta respons AI.
  Future<void> send(String question) async {
    final clean = question.trim();
    if (clean.isEmpty) return;

    final userMsg = AiMessage(
      role: 'user',
      text: clean,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isLoading: true,
      clearError: true,
    );

    final result = await ref.read(askAiProvider)(clean);

    if (result.failure != null) {
      state = state.copyWith(isLoading: false, error: result.failure!.message);
      return;
    }

    final assistantMsg = AiMessage(
      role: 'assistant',
      text: result.text!,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(
      messages: [...state.messages, assistantMsg],
      isLoading: false,
    );
  }

  void clearChat() => state = const AiChatState();
}

final aiChatProvider = NotifierProvider<AiChatNotifier, AiChatState>(
  AiChatNotifier.new,
);
