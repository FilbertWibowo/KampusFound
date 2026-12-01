abstract class TokenStore {
  Future<void> saveToken(String token);
  Future<String?> readToken();
  Future<void> clearToken();

  Future<void> writeToken(String token) => saveToken(token);
  Future<void> deleteToken() => clearToken();
}

abstract class KeyValueStore {
  Future<void> write(String key, String value);
  Future<String?> read(String key);
  Future<void> remove(String key);

  Future<String?> get(String key) => read(key);
  Future<void> set(String key, String value) => write(key, value);
  Future<void> delete(String key) => remove(key);
}

class MemoryTokenStore extends TokenStore {
  String? _token;

  @override
  Future<void> saveToken(String token) async => _token = token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> clearToken() async => _token = null;
}

class MemoryKeyValueStore extends KeyValueStore {
  final Map<String, String> _map = {};

  @override
  Future<void> write(String key, String value) async => _map[key] = value;

  @override
  Future<String?> read(String key) async => _map[key];

  @override
  Future<void> remove(String key) async => _map.remove(key);
}
