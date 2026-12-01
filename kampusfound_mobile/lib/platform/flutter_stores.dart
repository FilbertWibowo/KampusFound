import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/stores.dart';

class FlutterSecureTokenStore implements TokenStore {
  static const _key = 'kf_sanctum_token';
  final FlutterSecureStorage _storage;

  const FlutterSecureTokenStore([
    this._storage = const FlutterSecureStorage(),
  ]);

  @override
  Future<void> saveToken(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, token);
    }
  }

  @override
  Future<String?> readToken() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_key);
    }
  }

  @override
  Future<void> clearToken() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  @override
  Future<void> writeToken(String token) => saveToken(token);

  @override
  Future<void> deleteToken() => clearToken();
}

class SharedPrefsKeyValueStore implements KeyValueStore {
  @override
  Future<void> write(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  @override
  Future<String?> read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key);
  }

  @override
  Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  @override
  Future<String?> get(String key) => read(key);

  @override
  Future<void> set(String key, String value) => write(key, value);

  @override
  Future<void> delete(String key) => remove(key);
}
