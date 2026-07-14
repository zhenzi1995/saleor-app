import 'dart:convert';

import 'package:web/web.dart' as web;

import 'logto_web_auth.dart';

class LogtoSessionStore {
  static const _key = 'lynk_logto_auth_session';

  static void save(LogtoWebAuthSession session) {
    web.window.sessionStorage.setItem(
      _key,
      jsonEncode({
        'codeVerifier': session.codeVerifier,
        'state': session.state,
        'redirectUri': session.redirectUri,
      }),
    );
  }

  static LogtoWebAuthSession? load() {
    final raw = web.window.sessionStorage.getItem(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return LogtoWebAuthSession(
        authUrl: Uri.parse('about:blank'),
        codeVerifier: json['codeVerifier'] as String,
        state: json['state'] as String,
        redirectUri: json['redirectUri'] as String,
      );
    } catch (_) {
      return null;
    }
  }

  static void clear() {
    web.window.sessionStorage.removeItem(_key);
  }
}
