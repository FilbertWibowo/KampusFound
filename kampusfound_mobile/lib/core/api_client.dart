import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';
import 'api_exception.dart';

class ApiResponse {
  final int statusCode;
  final Map<String, dynamic> body;
  const ApiResponse(this.statusCode, this.body);

  dynamic operator [](String key) => body[key];
}

class ApiClient {
  final String baseUrl;
  final http.Client _http;
  final Duration timeout;
  String? token;
  bool simulateOffline = false;
  Future<void> Function()? onUnauthorized;

  ApiClient({
    String? baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 10),
    this.onUnauthorized,
  })  : baseUrl = baseUrl ?? apiBaseUrl,
        _http = httpClient ?? http.Client();

  bool get hasToken => token != null && token!.isNotEmpty;
  void setAuthToken(String t) => token = t;
  void clearAuthToken() => token = null;

  Future<ApiResponse> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<ApiResponse> post(String path, {Map<String, dynamic>? body}) =>
      _send('POST', path, body: body);

  Future<ApiResponse> patch(String path, {Map<String, dynamic>? body}) =>
      _send('PATCH', path, body: body);

  Future<ApiResponse> delete(String path) => _send('DELETE', path);

  Future<ApiResponse> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    if (simulateOffline) {
      throw const NetworkException('Mode Offline aktif — tidak ada koneksi jaringan.');
    }

    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: (query != null && query.isNotEmpty) ? query : null,
    );
    final req = http.Request(method, uri)
      ..headers['Accept'] = 'application/json'
      ..headers['Content-Type'] = 'application/json';

    if (token != null && token!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $token';
    }
    if (body != null) {
      req.body = jsonEncode(body);
    }

    final http.Response res;
    try {
      res = await http.Response.fromStream(
        await _http.send(req).timeout(timeout),
      );
    } on TimeoutException {
      throw const NetworkException('Server tidak merespons (timeout 10 detik).');
    } on http.ClientException {
      throw const NetworkException('Koneksi jaringan terputus atau server sedang offline.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const NetworkException();
    }

    return _decode(res);
  }

  Future<ApiResponse> _decode(http.Response res) async {
    if (res.statusCode == 204) {
      return const ApiResponse(204, {'status': true, 'message': 'OK', 'data': null});
    }

    Map<String, dynamic> decoded = {};
    if (res.body.isNotEmpty) {
      try {
        final parsed = jsonDecode(res.body);
        if (parsed is Map<String, dynamic>) {
          decoded = parsed;
        }
      } catch (_) {
        if (res.statusCode >= 500) {
          throw const ServerException();
        }
      }
    }

    final message = (decoded['message'] as String?) ?? 'Terjadi kesalahan (${res.statusCode})';

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return ApiResponse(res.statusCode, decoded);
    }

    switch (res.statusCode) {
      case 401:
        if (onUnauthorized != null) {
          unawaited(onUnauthorized!());
        }
        throw UnauthorizedException(message);
      case 403:
        throw ForbiddenException(message);
      case 404:
        throw NotFoundException(message);
      case 409:
        throw ConflictException(message, _extractErrors(decoded['errors']));
      case 422:
        throw ValidationException(message, _extractErrors(decoded['errors']));
      case 429:
        final retrySec = int.tryParse(res.headers['retry-after'] ?? '60') ?? 60;
        throw RateLimitException(message, retryAfterSeconds: retrySec);
      default:
        if (res.statusCode >= 500) {
          throw ServerException(message);
        }
        throw ServerException(message);
    }
  }

  Map<String, List<String>> _extractErrors(dynamic rawErrors) {
    final errMap = <String, List<String>>{};
    if (rawErrors is Map) {
      rawErrors.forEach((k, v) {
        if (v is List) {
          errMap[k.toString()] = v.map((e) => e.toString()).toList();
        } else if (v is String) {
          errMap[k.toString()] = [v];
        }
      });
    }
    return errMap;
  }
}
