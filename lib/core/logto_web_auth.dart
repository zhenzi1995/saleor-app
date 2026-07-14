import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:logto_dart_sdk/logto_dart_sdk.dart';

// ignore: implementation_imports
import 'package:logto_dart_sdk/src/modules/logto_storage_strategy.dart';

import '../config/logto_config.dart';
import 'logto_token_store.dart';

class LogtoWebAuthSession {
  const LogtoWebAuthSession({
    required this.authUrl,
    required this.codeVerifier,
    required this.state,
    required this.redirectUri,
  });

  final Uri authUrl;
  final String codeVerifier;
  final String state;
  final String redirectUri;
}

OidcProviderConfig? _cachedOidcConfig;

Future<OidcProviderConfig> _loadOidcConfig(http.Client httpClient) async {
  if (_cachedOidcConfig != null) return _cachedOidcConfig!;

  final discoveryUri = Uri.parse(LogtoAppConfig.endpoint).replace(
    path: '/oidc/.well-known/openid-configuration',
  );
  _cachedOidcConfig = await fetchOidcConfig(
    httpClient,
    discoveryUri.toString(),
  );
  return _cachedOidcConfig!;
}

String _generateRandomString([int length = 64]) {
  final random = Random.secure();
  return base64UrlEncode(List.generate(length, (_) => random.nextInt(256)))
      .split('=')[0];
}

String _generateCodeVerifier() => _generateRandomString();

String _generateCodeChallenge(String verifier) {
  return base64Url
      .encode(sha256.convert(ascii.encode(verifier)).bytes)
      .replaceAll('=', '');
}

Future<LogtoWebAuthSession> createLogtoWebAuthSession({
  required http.Client httpClient,
}) async {
  final codeVerifier = _generateCodeVerifier();
  final codeChallenge = _generateCodeChallenge(codeVerifier);
  final state = _generateRandomString();
  final redirectUri = LogtoAppConfig.redirectUri;
  const scopes = ['email'];

  final oidcConfig = await _loadOidcConfig(httpClient);

  final authUrl = generateSignInUri(
    authorizationEndpoint: oidcConfig.authorizationEndpoint,
    clientId: LogtoAppConfig.appId,
    redirectUri: redirectUri,
    codeChallenge: codeChallenge,
    state: state,
    scopes: scopes,
  );

  return LogtoWebAuthSession(
    authUrl: authUrl,
    codeVerifier: codeVerifier,
    state: state,
    redirectUri: redirectUri,
  );
}

Future<LogtoCodeTokenResponse> exchangeLogtoAuthCode({
  required http.Client httpClient,
  required LogtoStorageStrategy storage,
  required LogtoWebAuthSession session,
  required String callbackUri,
}) async {
  final code = verifyAndParseCodeFromCallbackUri(
    callbackUri,
    session.redirectUri,
    session.state,
  );

  final oidcConfig = await _loadOidcConfig(httpClient);

  final tokenResponse = await fetchTokenByAuthorizationCode(
    httpClient: httpClient,
    tokenEndPoint: oidcConfig.tokenEndpoint,
    code: code,
    codeVerifier: session.codeVerifier,
    clientId: LogtoAppConfig.appId,
    redirectUri: session.redirectUri,
  );

  await LogtoTokenStore.saveFromCodeResponse(storage, tokenResponse);
  return tokenResponse;
}

bool isLogtoCallbackUrl(
  String url, {
  String? redirectUri,
}) {
  final target = redirectUri ?? LogtoAppConfig.redirectUri;
  if (target.startsWith('http')) {
    final parsed = Uri.tryParse(url);
    if (parsed == null) return false;
    return parsed.origin == Uri.parse(target).origin &&
        parsed.path.endsWith(LogtoAppConfig.webCallbackPath) &&
        parsed.queryParameters.containsKey('code');
  }
  return url.startsWith(target);
}

/// App 启动时预热 OIDC 配置，减少打开登录页等待
Future<void> warmLogtoOidcConfig(http.Client httpClient) {
  return _loadOidcConfig(httpClient);
}
