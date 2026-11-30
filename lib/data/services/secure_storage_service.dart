import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction over secret key-value storage for testability.
abstract class SecretStore {
  Future<String?> readGithubToken();
  Future<void> writeGithubToken(String token);
  Future<void> deleteGithubToken();

  Future<String?> readEncryptionPassphrase();
  Future<void> writeEncryptionPassphrase(String passphrase);
  Future<void> deleteEncryptionPassphrase();
}

/// Production secret storage backed by OS Keystore / Keychain.
class FlutterSecureSecretStore implements SecretStore {
  FlutterSecureSecretStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'reportking_github_pat';
  static const _passphraseKey = 'reportking_encryption_passphrase';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readGithubToken() => _storage.read(key: _tokenKey);

  @override
  Future<void> writeGithubToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> deleteGithubToken() => _storage.delete(key: _tokenKey);

  @override
  Future<String?> readEncryptionPassphrase() =>
      _storage.read(key: _passphraseKey);

  @override
  Future<void> writeEncryptionPassphrase(String passphrase) =>
      _storage.write(key: _passphraseKey, value: passphrase);

  @override
  Future<void> deleteEncryptionPassphrase() =>
      _storage.delete(key: _passphraseKey);
}

/// In-memory secret store for tests.
class InMemorySecretStore implements SecretStore {
  String? _token;
  String? _passphrase;

  @override
  Future<String?> readGithubToken() async => _token;

  @override
  Future<void> writeGithubToken(String token) async => _token = token;

  @override
  Future<void> deleteGithubToken() async => _token = null;

  @override
  Future<String?> readEncryptionPassphrase() async => _passphrase;

  @override
  Future<void> writeEncryptionPassphrase(String passphrase) async =>
      _passphrase = passphrase;

  @override
  Future<void> deleteEncryptionPassphrase() async => _passphrase = null;
}
