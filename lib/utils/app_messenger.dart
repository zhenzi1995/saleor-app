import 'package:flutter/material.dart';

import '../core/auth_service.dart';
import '../l10n/app_strings.dart';
import '../models/dial_code.dart';

enum AppMessageKind { info, success, warning, error }

/// 顶部浮动提示，3 秒后自动关闭，按状态着色
extension AppMessenger on BuildContext {
  void showAppMessage(
    String message, {
    AppMessageKind kind = AppMessageKind.info,
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 3),
  }) {
    final media = MediaQuery.of(this);
    final top = media.padding.top;
    final height = media.size.height;
    const snackBarHeight = 56.0;
    const gap = 12.0;
    // HomeScreen AppBar toolbarHeight = 64，提示需显示在 AppBar 下方
    const appBarHeight = 64.0;
    final style = _messageStyle(kind);

    ScaffoldMessenger.of(this)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(style.icon, color: style.accent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          duration: duration,
          behavior: SnackBarBehavior.floating,
          backgroundColor: style.background,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: style.accent.withValues(alpha: 0.55)),
          ),
          margin: EdgeInsets.only(
            bottom: height -
                top -
                appBarHeight -
                gap -
                snackBarHeight,
            left: 16,
            right: 16,
          ),
          action: action,
        ),
      );
  }

  void showAppSuccess(String message, {SnackBarAction? action}) =>
      showAppMessage(message, kind: AppMessageKind.success, action: action);

  void showAppError(String message, {SnackBarAction? action}) =>
      showAppMessage(message, kind: AppMessageKind.error, action: action);

  void showAppWarning(String message, {SnackBarAction? action}) =>
      showAppMessage(message, kind: AppMessageKind.warning, action: action);
}

class _MessageStyle {
  const _MessageStyle({
    required this.background,
    required this.accent,
    required this.icon,
  });

  final Color background;
  final Color accent;
  final IconData icon;
}

_MessageStyle _messageStyle(AppMessageKind kind) => switch (kind) {
      AppMessageKind.success => const _MessageStyle(
          background: Color(0xFF0F2A22),
          accent: Color(0xFF55F0A6),
          icon: Icons.check_circle_outline,
        ),
      AppMessageKind.error => const _MessageStyle(
          background: Color(0xFF351522),
          accent: Color(0xFFFF5A7A),
          icon: Icons.error_outline,
        ),
      AppMessageKind.warning => const _MessageStyle(
          background: Color(0xFF2E2810),
          accent: Color(0xFFFFE878),
          icon: Icons.warning_amber_rounded,
        ),
      AppMessageKind.info => const _MessageStyle(
          background: Color(0xFF152038),
          accent: Color(0xFF66F7FF),
          icon: Icons.info_outline,
        ),
    };

String localizeGraphQLError(String message, AppStrings strings) {
  final lower = message.toLowerCase();
  if (lower.contains('not valid for the address') ||
      lower.contains('invalid phone')) {
    return strings.addressInvalid;
  }
  if (lower.contains('postal') || lower.contains('zip')) {
    return strings.postalInvalid;
  }
  if (AuthService.isAuthError(message) || AuthService.isPermissionError(message)) {
    return strings.sessionExpired;
  }
  return message;
}

String formatPhoneWithDial(DialCode dial, String local) => dial.formatPhone(local);
