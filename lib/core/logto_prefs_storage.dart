// LogtoStorageStrategy 未从公开 API 导出，需使用内部路径。
// ignore: implementation_imports
import 'package:logto_dart_sdk/src/modules/logto_storage_strategy.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// macOS 沙盒下 Keychain 需额外 entitlement，改用 SharedPreferences 存 Logto token。
class PreferencesLogtoStorage implements LogtoStorageStrategy {
  static const _prefix = 'logto_secure_';

  @override
  Future<void> delete({required String key}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefix$key');
  }

  @override
  Future<String?> read({required String key}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('$_prefix$key');
  }

  @override
  Future<void> write({required String key, required String? value}) async {
    final prefs = await SharedPreferences.getInstance();
    final storageKey = '$_prefix$key';
    if (value == null) {
      await prefs.remove(storageKey);
    } else {
      await prefs.setString(storageKey, value);
    }
  }
}
