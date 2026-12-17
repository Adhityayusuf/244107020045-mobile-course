import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/monitoring.dart';
import '../data/providers.dart';

final _prefsRepositoryProvider = prefsRepositoryProvider;

/// Versi aplikasi dari pubspec (nama + versi + build number).
/// Gagal diambil hanya jika platform tidak mendukung (aman di test).
final appVersionProvider = FutureProvider<String?>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return '${info.version}+${info.buildNumber}';
  } catch (_) {
    return null;
  }
});

/// Menampilkan waktu terakhir aplikasi dibuka (dari SharedPreferences).
final lastOpenedProvider = FutureProvider<String?>((ref) {
  return ref.watch(_prefsRepositoryProvider).getLastOpened();
});

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _apiKeyCtrl = TextEditingController();

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  Future<void> _simpanApiKey() async {
    final clean = _apiKeyCtrl.text.trim();
    if (clean.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('API key kosong, tidak disimpan.')),
      );
      return;
    }
    try {
      await ref.read(apiKeyStoreProvider).save(clean);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('API key gagal disimpan ke secure storage.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    // Kolom langsung dikosongkan: key tidak ditampilkan ulang di layar.
    _apiKeyCtrl.clear();
    ref.invalidate(apiKeyConfiguredProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('API key disimpan ke secure storage.')),
    );
  }

  Future<void> _hapusApiKey() async {
    try {
      await ref.read(apiKeyStoreProvider).clear();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('API key gagal dihapus dari secure storage.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    ref.invalidate(apiKeyConfiguredProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('API key dihapus dari secure storage.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = ref.watch(darkModeProvider);
    final lastOpened = ref.watch(lastOpenedProvider).value;
    final keyConfigured = ref.watch(apiKeyConfiguredProvider).value ?? false;
    final version = ref.watch(appVersionProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Tema gelap'),
            subtitle: const Text('Disimpan via SharedPreferences'),
            value: dark.value ?? false,
            onChanged: (_) => ref.read(darkModeProvider.notifier).toggle(),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Terakhir dibuka'),
            subtitle: Text(lastOpened ?? 'Belum tercatat'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Versi rilis beta'),
            subtitle: Text(version ?? 'Tidak tersedia'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.monitor_heart_outlined),
            title: const Text('Status monitoring'),
            subtitle: Text(Monitoring.statusInfo),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.feedback_outlined),
            title: const Text('Kirim umpan balik beta'),
            subtitle: const Text(
              'Mencatat event beta_feedback_sent (tanpa data pribadi).',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Monitoring.logBetaFeedbackSent();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      Monitoring.firebaseReady
                          ? 'Umpan balik terkirim ke Analytics.'
                          : 'Umpan balik dicatat ke log lokal '
                                '(Firebase belum dikonfigurasi).',
                    ),
                  ),
                );
              }
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.key),
            title: const Text('API Key AI (Gemini)'),
            subtitle: Text(
              keyConfigured
                  ? 'API key tersimpan (disamarkan) di secure storage.'
                  : 'Belum ada API key tersimpan di secure storage.',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const Key('api-key-field'),
              controller: _apiKeyCtrl,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Masukkan API Key Gemini',
                hintText: 'Tempel API key di sini',
                border: OutlineInputBorder(),
                helperText:
                    'Disimpan di secure storage dan tidak ditampilkan ulang.',
              ),
              onSubmitted: (_) => _simpanApiKey(),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('save-api-key'),
                    onPressed: _simpanApiKey,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Simpan API key'),
                  ),
                ),
                if (keyConfigured) ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    key: const Key('clear-api-key'),
                    onPressed: _hapusApiKey,
                    child: const Text('Hapus'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
