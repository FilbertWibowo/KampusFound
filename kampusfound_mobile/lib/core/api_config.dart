const bool _isWeb = bool.fromEnvironment('dart.library.js_util');
const String _envApiUrl = String.fromEnvironment('API_URL', defaultValue: '');

String get apiBaseUrl {
  if (_envApiUrl.isNotEmpty) return _envApiUrl;
  if (_isWeb) return 'http://127.0.0.1:8000/api/v1';
  return 'http://10.0.2.2:8000/api/v1';
}
