import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth_service.dart';
import '../core/graphql_client.dart';
import '../navigation/app_navigator.dart';
import '../providers/providers.dart';
import '../screens/login_screen.dart';

bool _loginRedirectInProgress = false;
DateTime? _lastLoginRedirectAt;

bool _inLoginRedirectCooldown() {
  final last = _lastLoginRedirectAt;
  if (last == null) return false;
  return DateTime.now().difference(last) < const Duration(seconds: 3);
}

bool isSessionExpiredError(Object error) {
  if (error is SessionExpiredException) return true;
  if (error is GraphQLException) {
    return AuthService.needsAuthRecovery(error.message);
  }
  return AuthService.needsAuthRecovery(error.toString());
}

/// 登录过期时清除本地会话，回到首页并打开登录页（需用户点击「登录」后再走 Logto）。
Future<bool> redirectToLoginOnSessionExpired(
  BuildContext context,
  WidgetRef ref, {
  Object? error,
}) async {
  if (error != null && !isSessionExpiredError(error)) return false;
  if (_loginRedirectInProgress || _inLoginRedirectCooldown()) return false;

  _loginRedirectInProgress = true;
  try {
    var auth = ref.read(authServiceProvider);
    if (auth.isAuthenticated) {
      await auth.signOut();
      auth = ref.read(authServiceProvider);
    }

    ref.read(authRevisionProvider.notifier).state++;

    final navigator = context.mounted
        ? Navigator.of(context)
        : appNavigatorKey.currentState;
    final nav = navigator ?? appNavigatorKey.currentState;
    if (nav == null) return false;

    _lastLoginRedirectAt = DateTime.now();
    nav.popUntil((route) => route.isFirst);

    ref.read(chatWebViewSuspendedProvider.notifier).state = true;
    ref.read(chatWebViewSuspendProvider.notifier).state++;
    final ok = await nav.push<bool>(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    if (ok == true) {
      ref.read(authRevisionProvider.notifier).state++;
    }
    return true;
  } finally {
    _loginRedirectInProgress = false;
  }
}
