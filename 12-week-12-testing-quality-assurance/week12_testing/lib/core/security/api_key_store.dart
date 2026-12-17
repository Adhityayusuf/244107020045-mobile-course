import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraksi penyimpanan API key AI.
///
/// Akses `flutter_secure_storage` dibungkus di satu tempat agar widget dan
/// repository tidak pernah menyentuh plugin platform secara langsung dan
/// penyimpanan mudah diganti dengan versi palsu saat test.
abstract interface class ApiKeyStore {
  /// Nilai key yang tersimpan, atau `null` bila belum ada.
  Future<String?> read();

  /// `true` bila ada key tersimpan yang tidak kosong.
  Future<bool> hasKey();

  /// Simpan key (spasi di awal/akhir dipangkas). Nilai kosong menghapus key.
  Future<void> save(String value);

  /// Hapus key dari secure storage.
  Future<void> clear();
}

/// Implementasi yang memakai Android Keystore / iOS Keychain lewat
/// `flutter_secure_storage`.
///
/// Versi 11.2.0 memakai default yang kuat di Android: pembungkus kunci
/// RSA-OAEP SHA-256 dan enkripsi data AES-GCM (opsi `encryptedSharedPreferences`
/// dari versi lama sudah tidak ada).
class SecureApiKeyStore implements ApiKeyStore {
  SecureApiKeyStore([FlutterSecureStorage? storage])
    : _storage =
          storage ?? const FlutterSecureStorage(aOptions: AndroidOptions());

  final FlutterSecureStorage _storage;

  /// Nama entri di secure storage; tidak pernah ditulis ke preferensi biasa.
  static const storageKey = 'ai_api_key';

  @override
  Future<String?> read() async {
    final value = await _storage.read(key: storageKey);
    if (value == null || value.trim().isEmpty) return null;
    return value;
  }

  @override
  Future<bool> hasKey() async => (await read()) != null;

  @override
  Future<void> save(String value) async {
    final clean = value.trim();
    if (clean.isEmpty) {
      await clear();
      return;
    }
    await _storage.write(key: storageKey, value: clean);
  }

  @override
  Future<void> clear() => _storage.delete(key: storageKey);
}
