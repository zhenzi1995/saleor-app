import 'dart:convert';

import 'package:logto_dart_sdk/logto_dart_sdk.dart';

// ignore: implementation_imports
import 'package:logto_dart_sdk/src/modules/logto_storage_strategy.dart';

/// 与 logto_dart_sdk 内部 TokenStorage 使用相同 key，便于 LogtoClient 读写。
class LogtoTokenStore {
  static const _accessTokenKey = 'logto_access_token';
  static const _refreshTokenKey = 'logto_refresh_token';
  static const _idTokenKey = 'logto_id_token';

  /// SDK 默认 OpenID access token 的 map key（无 resource 时为 `@`）。
  static const defaultAccessTokenMapKey = '@';

  static Future<void> saveFromCodeResponse(
    LogtoStorageStrategy storage,
    LogtoCodeTokenResponse response,
  ) async {
    final scopes = response.scope.split(' ')..removeWhere((s) => s.isEmpty);
    final expiresAt = DateTime.now()
        .add(Duration(seconds: response.expiresIn))
        .toUtc();

    final accessMap = {
      defaultAccessTokenMapKey: AccessToken(
        token: response.accessToken,
        scope: _encodeScopes(scopes),
        expiresAt: expiresAt,
      ).toJson(),
    };

    await Future.wait<void>([
      storage.write(
        key: _accessTokenKey,
        value: jsonEncode(accessMap),
      ),
      storage.write(key: _idTokenKey, value: response.idToken),
      storage.write(key: _refreshTokenKey, value: response.refreshToken),
    ]);
  }

  static Future<String?> readAccessToken(LogtoStorageStrategy storage) async {
    final raw = await storage.read(key: _accessTokenKey);
    if (raw == null || raw.isEmpty) return null;

    try {
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final normalized = await _normalizeAccessTokenMap(storage, map);
      final entry = normalized[defaultAccessTokenMapKey];
      if (entry is! Map<String, dynamic>) return null;

      final token = AccessToken.fromJson(entry);
      if (token.isExpired) return null;
      return token.token;
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>> _normalizeAccessTokenMap(
    LogtoStorageStrategy storage,
    Map<String, dynamic> map,
  ) async {
    if (map.containsKey(defaultAccessTokenMapKey)) return map;

    // 迁移旧版错误 key（带 scope 前缀的 key）
    for (final entry in map.entries) {
      if (entry.value is Map<String, dynamic>) {
        final migrated = {defaultAccessTokenMapKey: entry.value};
        await storage.write(
          key: _accessTokenKey,
          value: jsonEncode(migrated),
        );
        return migrated;
      }
    }
    return map;
  }

  static Future<void> clear(LogtoStorageStrategy storage) async {
    await Future.wait<void>([
      storage.delete(key: _accessTokenKey),
      storage.delete(key: _refreshTokenKey),
      storage.delete(key: _idTokenKey),
    ]);
  }

  static String _encodeScopes(List<String> scopes) {
    final list = [...scopes]..sort();
    return list.join(' ');
  }
}
