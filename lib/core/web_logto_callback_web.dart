import 'package:web/web.dart' as web;

import '../config/logto_config.dart';
import 'auth_service.dart';
import 'logto_session_store.dart';

Future<bool> tryCompleteWebLogtoCallback(AuthService auth) async {
  if (!LogtoAppConfig.isWebCallbackLocation) return false;

  final uri = Uri.base;
  if (!uri.queryParameters.containsKey('code')) return false;

  final session = LogtoSessionStore.load();
  if (session == null) return false;

  try {
    auth.restoreWebAuthSession(session);
    await auth.completeWebSignIn(uri.toString());
    LogtoSessionStore.clear();
    _stripCallbackFromUrl();
    return true;
  } catch (_) {
    LogtoSessionStore.clear();
    _stripCallbackFromUrl();
    rethrow;
  }
}

void redirectToLogtoAuth(Uri authUrl) {
  web.window.location.href = authUrl.toString();
}

void _stripCallbackFromUrl() {
  final base = Uri.base;
  var path = base.path;
  const suffix = LogtoAppConfig.webCallbackPath;
  if (path.endsWith('/$suffix')) {
    path = path.substring(0, path.length - suffix.length);
  } else if (path.endsWith('/$suffix/')) {
    path = path.substring(0, path.length - suffix.length - 1);
  }
  if (path.isEmpty) path = '/';
  if (!path.endsWith('/')) path = '$path/';

  final clean = Uri(
    scheme: base.scheme,
    host: base.host,
    port: base.hasPort ? base.port : null,
    path: path,
  );
  web.window.history.replaceState(null, '', clean.toString());
}
