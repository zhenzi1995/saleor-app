import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:logto_dart_sdk/logto_dart_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ignore: implementation_imports
import 'package:logto_dart_sdk/src/modules/logto_storage_strategy.dart';

import 'graphql_client.dart';
import 'logto_token_store.dart';
import 'logto_web_auth.dart';

class AuthService {
  AuthService(
    this._client,
    this._logto,
    this._httpClient,
    this._logtoStorage,
  );

  GraphQLClient _client;
  final LogtoClient _logto;
  final http.Client _httpClient;
  final LogtoStorageStrategy _logtoStorage;
  static const _emailKey = 'saleor_user_email';

  String? _accessToken;
  String? _email;
  LogtoWebAuthSession? _webAuthSession;

  /// 登录态变化时通知 Riverpod 刷新 UI（由 provider 注入）
  void Function()? onAuthStateChanged;

  String? get accessToken => _accessToken;
  String? get email => _email;
  bool get isAuthenticated => _accessToken != null && _accessToken!.isNotEmpty;

  /// GraphQL 客户端重建后重新绑定，并把内存中的 token 同步到新 client
  void bindClient(GraphQLClient client) {
    _client = client;
    applyTokenTo(client);
  }

  void applyTokenTo(GraphQLClient client) {
    client.accessToken = _accessToken;
  }

  static const _networkTimeout = Duration(seconds: 8);

  Future<void> loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    await _clearLegacySaleorTokens(prefs);

    try {
      final authenticated = await _logto.isAuthenticated.timeout(
        _networkTimeout,
        onTimeout: () => false,
      );
      if (authenticated) {
        await _syncFromLogto(prefs).timeout(_networkTimeout);
      } else {
        _accessToken = null;
        _email = null;
        applyTokenTo(_client);
        await prefs.remove(_emailKey);
      }
    } catch (_) {
      _accessToken = null;
      _email = prefs.getString(_emailKey);
      applyTokenTo(_client);
    }
  }

  /// 内嵌 WebView / PWA 登录：生成授权 URL
  Future<LogtoWebAuthSession> beginWebSignIn() async {
    _webAuthSession = await createLogtoWebAuthSession(httpClient: _httpClient);
    return _webAuthSession!;
  }

  /// PWA 整页跳转后从 sessionStorage 恢复 session
  void restoreWebAuthSession(LogtoWebAuthSession session) {
    _webAuthSession = session;
  }

  /// 内嵌 WebView 登录：拦截 redirect 后换 token
  Future<void> completeWebSignIn(String callbackUri) async {
    final session = _webAuthSession;
    if (session == null) {
      throw StateError('Web sign-in session not started');
    }

    final tokenResponse = await exchangeLogtoAuthCode(
      httpClient: _httpClient,
      storage: _logtoStorage,
      session: session,
      callbackUri: callbackUri,
    );
    _webAuthSession = null;

    _accessToken = tokenResponse.accessToken;
    applyTokenTo(_client);

    final prefs = await SharedPreferences.getInstance();
    _email = _emailFromIdToken(tokenResponse.idToken) ?? await _resolveEmail();
    if (_email != null && _email!.isNotEmpty) {
      await prefs.setString(_emailKey, _email!);
    }
    onAuthStateChanged?.call();
  }

  Future<void> signOut() async {
    await LogtoTokenStore.clear(_logtoStorage);

    _accessToken = null;
    _email = null;
    _webAuthSession = null;
    applyTokenTo(_client);

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_emailKey);
    onAuthStateChanged?.call();
  }

  static bool isAuthError(String message) {
    final lower = message.toLowerCase();
    return lower.contains('signature has expired') ||
        lower.contains('invalid token') ||
        lower.contains('token expired') ||
        lower.contains('jwt') ||
        lower.contains('expired') && lower.contains('signature');
  }

  static bool isPermissionError(String message) {
    final lower = message.toLowerCase();
    return lower.contains('authenticated_user') ||
        lower.contains('permission') ||
        lower.contains('not authorized') ||
        lower.contains('sign in');
  }

  static bool needsAuthRecovery(String message) {
    return isAuthError(message) || isPermissionError(message);
  }

  /// 尝试用 Logto refresh token 换新 access token；失败则清除本地登录态
  Future<void> recoverFromAuthError() async {
    if (await refreshToken()) return;
    await signOut();
  }

  Future<bool> refreshToken() async {
    try {
      if (!await _logto.isAuthenticated.timeout(
        _networkTimeout,
        onTimeout: () => false,
      )) {
        return false;
      }
    } catch (_) {
      return false;
    }

    _client.accessToken = null;
    try {
      final token = await _logto.getAccessToken().timeout(_networkTimeout);
      _accessToken = token?.token ??
          await LogtoTokenStore.readAccessToken(_logtoStorage);
      if (_accessToken == null || _accessToken!.isEmpty) return false;

      applyTokenTo(_client);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _syncFromLogto(SharedPreferences prefs) async {
    var token = await _logto.getAccessToken().timeout(_networkTimeout);
    _accessToken = token?.token ?? await LogtoTokenStore.readAccessToken(_logtoStorage);
    applyTokenTo(_client);

    _email = await _resolveEmail().timeout(
      _networkTimeout,
      onTimeout: () => prefs.getString(_emailKey),
    );
    if (_email != null && _email!.isNotEmpty) {
      await prefs.setString(_emailKey, _email!);
    }
  }

  String? _emailFromIdToken(String idToken) {
    try {
      final parts = idToken.split('.');
      if (parts.length < 2) return null;
      final normalized = base64Url.normalize(parts[1]);
      final payload = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (payload is Map<String, dynamic>) {
        final email = payload['email'];
        if (email is String && email.isNotEmpty) return email;
      }
    } catch (_) {}
    return null;
  }

  Future<String?> _resolveEmail() async {
    try {
      final claims = await _logto.idTokenClaims;
      if (claims?.email != null && claims!.email!.isNotEmpty) {
        return claims.email;
      }
    } catch (_) {}

    try {
      final userInfo = await _logto.getUserInfo();
      if (userInfo.email != null && userInfo.email!.isNotEmpty) {
        return userInfo.email;
      }
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_emailKey);
  }

  Future<void> _clearLegacySaleorTokens(SharedPreferences prefs) async {
    await prefs.remove('saleor_access_token');
    await prefs.remove('saleor_refresh_token');
  }
}

Future<T> withAuthRetry<T>(
  AuthService auth,
  GraphQLClient client,
  Future<T> Function() request,
) async {
  auth.applyTokenTo(client);
  try {
    return await request();
  } on GraphQLException catch (e) {
    if (!AuthService.needsAuthRecovery(e.message)) {
      rethrow;
    }

    await auth.loadFromStorage();
    auth.applyTokenTo(client);
    if (auth.isAuthenticated) {
      try {
        return await request();
      } on GraphQLException catch (retryError) {
        if (!AuthService.isAuthError(retryError.message)) {
          rethrow;
        }
      }
    }

    if (auth.isAuthenticated) {
      await auth.recoverFromAuthError();
      auth.applyTokenTo(client);
      if (auth.isAuthenticated) {
        return await request();
      }
    }

    throw SessionExpiredException(e.message);
  }
}
