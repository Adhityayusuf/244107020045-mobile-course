import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../providers/ai_providers.dart';
import '../widgets/ai_message_bubble.dart';

/// Halaman obrolan AI: input teks, daftar pesan, indikator loading, dan
/// pesan error yang ramah pengguna.
class AiChatPage extends ConsumerStatefulWidget {
  const AiChatPage({super.key});

  @override
  ConsumerState<AiChatPage> createState() => _AiChatPageState();
}

class _AiChatPageState extends ConsumerState<AiChatPage> {
  final _controller = TextEditingController();
  bool _apiKeyConfigured = false;

  bool get _isDemoMode => kIsWeb && Uri.base.queryParameters['demo'] != null;

  @override
  void initState() {
    super.initState();
    if (!_isDemoMode) {
      _cekApiKey();
    } else {
      _apiKeyConfigured = true;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _cekApiKey() async {
    final storage = const FlutterSecureStorage();
    final key = await storage.read(key: 'ai_api_key');
    if (!mounted) return;
    setState(() => _apiKeyConfigured = (key != null && key.isNotEmpty));
  }

  Future<void> _kirim() async {
    final notifier = ref.read(aiChatProvider.notifier);
    await notifier.send(_controller.text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(aiChatProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asisten AI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Hapus obrolan',
            onPressed: () => ref.read(aiChatProvider.notifier).clearChat(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Peringatan bila API key belum diatur (diabaikan saat demo).
          if (!_apiKeyConfigured && !_isDemoMode)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Theme.of(context).colorScheme.errorContainer
                  .withValues(alpha: 0.3),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'API key AI belum diatur — buka Pengaturan untuk mengisi.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: asyncState.messages.length,
              itemBuilder: (context, index) {
                final message = asyncState.messages[index];
                return AiMessageBubble(message: message);
              },
            ),
          ),
          if (asyncState.isLoading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (asyncState.error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                asyncState.error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 13,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled: _apiKeyConfigured || _isDemoMode,
                    decoration: InputDecoration(
                      hintText: _apiKeyConfigured || _isDemoMode
                          ? 'Ketik pertanyaan…'
                          : 'Isi API key di Pengaturan dulu',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _kirim(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed:
                      (_apiKeyConfigured || _isDemoMode) &&
                          !asyncState.isLoading
                      ? _kirim
                      : null,
                  child: const Text('Kirim'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
