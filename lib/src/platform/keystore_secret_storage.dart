import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SecretStorage {
  Future<String?> read({required String key});
  Future<void> write({required String key, required String value});
  Future<void> delete({required String key});
  Future<void> migrateLegacyKey(String key);
}

/// New secrets are encrypted by Android Keystore AES-GCM and stored beneath
/// noBackupFilesDir. Legacy plugin values are read/deleted only during migration.
class KeystoreSecretStorage implements SecretStorage {
  KeystoreSecretStorage({
    MethodChannel? channel,
    FlutterSecureStorage? legacyStorage,
  }) : _channel = channel ?? const MethodChannel('moviebox_nexus/secret_vault'),
       _legacyStorage = legacyStorage ?? const FlutterSecureStorage();

  final MethodChannel _channel;
  final FlutterSecureStorage _legacyStorage;

  @override
  Future<String?> read({required String key}) =>
      _channel.invokeMethod<String>('read', <String, Object>{'key': key});

  @override
  Future<void> write({required String key, required String value}) async {
    await _channel.invokeMethod<bool>('write', <String, Object>{
      'key': key,
      'value': value,
    });
  }

  @override
  Future<void> delete({required String key}) async {
    await _channel.invokeMethod<bool>('delete', <String, Object>{'key': key});
  }

  @override
  Future<void> migrateLegacyKey(String key) async {
    final legacy = await _legacyStorage.read(key: key);
    if (legacy == null) return;
    final current = await read(key: key);
    if (current == null) await write(key: key, value: legacy);
    if (await read(key: key) != legacy) {
      throw StateError('Legacy secret migration could not be verified.');
    }
    await _legacyStorage.delete(key: key);
  }
}
