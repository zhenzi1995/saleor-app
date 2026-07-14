import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/chat_config.dart';
import '../services/chat_config_service.dart';
import 'providers.dart';

/// 本地 Chatwoot 脚本配置（不经过中间服务）
final chatConfigProvider = Provider<ChatConfig?>((ref) {
  ref.watch(authRevisionProvider);
  final auth = ref.watch(authServiceProvider);
  if (!auth.isAuthenticated) return null;

  final email = auth.email?.trim().toLowerCase();
  if (email == null || email.isEmpty) return null;

  return ChatConfigService.buildLocalConfig(email: email);
});
