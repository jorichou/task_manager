// lib/services/secure_token_storage.dart

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureTokenStorage {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _keyAccess = 'google_access_token';
  static const _keyRefresh = 'google_refresh_token';
  static const _keyExpiry = 'google_token_expiry';

  Future<String?> readAccessToken() => _storage.read(key: _keyAccess);
  Future<void> writeAccessToken(String token) =>
      _storage.write(key: _keyAccess, value: token);

  Future<String?> readRefreshToken() => _storage.read(key: _keyRefresh);
  Future<void> writeRefreshToken(String token) =>
      _storage.write(key: _keyRefresh, value: token);

  Future<String?> readExpiry() => _storage.read(key: _keyExpiry);
  Future<void> writeExpiry(DateTime expiry) =>
      _storage.write(key: _keyExpiry, value: expiry.toIso8601String());

  Future<void> deleteAll() async {
    await _storage.delete(key: _keyAccess);
    await _storage.delete(key: _keyRefresh);
    await _storage.delete(key: _keyExpiry);
  }

  Future<bool> hasValidToken() async {
    final token = await readAccessToken();
    if (token == null) return false;
    final expiryStr = await readExpiry();
    if (expiryStr == null) return true;
    final expiry = DateTime.tryParse(expiryStr);
    if (expiry == null) return true;
    return DateTime.now().isBefore(expiry);
  }
}
