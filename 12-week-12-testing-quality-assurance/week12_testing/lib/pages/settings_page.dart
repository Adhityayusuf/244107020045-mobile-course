import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/monitoring.dart';
import '../data/providers.dart';

final _prefsRepositoryProvider = prefsRepositoryProvider;
final _secureStorage = FlutterSecureStorage();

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

/// API key AI yang disimpan di secure storage (tidak di kode sumber).
final aiApiKeyProvider = FutureProvider<String?>((ref) async {
  return await _secureStorage.read(key: 'ai_api_key');
});

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = ref.watch(darkModeProvider);
    final lastOpened = ref.watch(lastOpenedProvider).value;
    final apiKeyAsync = ref.watch(aiApiKeyProvider);
    final version = ref.watch(appVersionProvider).value;
    final apiKeyCtrl = TextEditingController(text: apiKeyAsync.value ?? '');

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
            subtitle: const Text(
              'Disimpan aman via flutter_secure_storage, tidak ada di kode sumber.',
            ),
          ),
          TextField(
            controller: apiKeyCtrl,
            decoration: const InputDecoration(
              labelText: 'Masukkan API Key Gemini',
              hintText: 'AIzaSy...',
              border: OutlineInputBorder(),
              helperText:
                  'Kunci hanya tersimpan di secure storage perangkat ini.',
            ),
            onSubmitted: (val) async {
              await _secureStorage.write(key: 'ai_api_key', value: val.trim());
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('API Key disimpan.')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
