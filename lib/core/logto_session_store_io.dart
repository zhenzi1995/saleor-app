import 'logto_web_auth.dart';

/// 原生端由 AuthService 内存保存 session，此处为占位实现。
class LogtoSessionStore {
  static void save(LogtoWebAuthSession session) {}

  static LogtoWebAuthSession? load() => null;

  static void clear() {}
}
