import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../data/models.dart';
import '../data/stores.dart';

class AuthController extends ChangeNotifier {
  final ApiClient api;
  final TokenStore tokenStore;
  final KeyValueStore cache;

  AppUser? _user;
  bool _isLoading = false;
  String? _errorMessage;

  AuthController({
    required this.api,
    required this.tokenStore,
    required this.cache,
  }) {
    // When ApiClient notifies on 401 Unauthorized, automatically log out
    api.onUnauthorized = () async {
      await logout();
    };
  }

  AppUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    final token = await tokenStore.readToken();
    if (token != null && token.isNotEmpty) {
      api.setAuthToken(token);
      final rawUser = await cache.get('auth_user_profile');
      if (rawUser != null) {
        try {
          _user = AppUser.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
          notifyListeners();
        } catch (_) {}
      }

      // Verify token with backend /auth/me
      try {
        final res = await api.get('/auth/me');
        _user = AppUser.fromJson(res['data'] as Map<String, dynamic>);
        await cache.set('auth_user_profile', jsonEncode(_user!.toJson()));
        notifyListeners();
      } catch (e) {
        if (e is UnauthorizedException) {
          await logout();
        }
      }
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await api.post('/auth/login', body: {
        'email': email,
        'password': password,
      });

      final payload = (res['data'] is Map<String, dynamic>)
          ? res['data'] as Map<String, dynamic>
          : res.body;
      final token = payload['token'] as String;
      final userData = payload['user'] as Map<String, dynamic>;

      await tokenStore.writeToken(token);
      api.setAuthToken(token);

      _user = AppUser.fromJson(userData);
      await cache.set('auth_user_profile', jsonEncode(_user!.toJson()));

      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Terjadi kesalahan sistem: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      if (api.hasToken) {
        await api.post('/auth/logout', body: {});
      }
    } catch (_) {
      // Best-effort logout
    } finally {
      await tokenStore.deleteToken();
      api.clearAuthToken();
      await cache.delete('auth_user_profile');
      await cache.delete('my_claims_list');
      await cache.delete('satpam_claims_all');
      _user = null;
      _errorMessage = null;
      notifyListeners();
    }
  }
}
