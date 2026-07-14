import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../screens/login_screen.dart';

/// 打开登录页；WebView 仅在用户点击「登录」后加载
Future<bool?> openLoginScreen(BuildContext context, WidgetRef ref) {
  ref.read(chatWebViewSuspendedProvider.notifier).state = true;
  ref.read(chatWebViewSuspendProvider.notifier).state++;
  return Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
  );
}
