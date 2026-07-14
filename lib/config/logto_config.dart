import 'package:flutter/foundation.dart';

/// Logto OIDC 配置
class LogtoAppConfig {
  static const endpoint = 'https://9xi4um.logto.app';
  static const appId = 'ccmtuxbbu3r1i0stm7v09';

  /// 原生 App（Android / iOS / macOS）回调
  static const nativeRedirectUri = 'io.logto://callback';

  /// PWA / Web 回调路径（相对站点根路径）
  static const webCallbackPath = 'logto-callback';

  static String get redirectUri =>
      kIsWeb ? webRedirectUri : nativeRedirectUri;

  static String get postSignOutRedirectUri => redirectUri;

  /// 当前部署 origin + /logto-callback
  /// 例：https://app.lynkvape.com/logto-callback
  static String get webRedirectUri {
    final base = Uri.base;
    final path = base.path.endsWith('/') ? base.path : '${base.path}/';
    return '${base.origin}$path$webCallbackPath';
  }

  static bool get isWebCallbackLocation {
    if (!kIsWeb) return false;
    final path = Uri.base.path;
    return path.endsWith('/$webCallbackPath') ||
        path.endsWith('/$webCallbackPath/');
  }
}
