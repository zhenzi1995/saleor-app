import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logto_session_store.dart';
import '../core/web_logto_callback.dart';
import '../l10n/app_strings.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';

/// PWA / Web：整页跳转 Logto，回调由 bootstrap 处理
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _redirecting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authServiceProvider);
    if (auth.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(true);
      });
    }
  }

  Future<void> _startLogin() async {
    if (_redirecting) return;
    setState(() {
      _redirecting = true;
      _error = null;
    });

    try {
      final auth = ref.read(authServiceProvider);
      if (auth.isAuthenticated) {
        if (mounted) Navigator.of(context).pop(true);
        return;
      }

      final session = await auth.beginWebSignIn();
      LogtoSessionStore.save(session);
      redirectToLogtoAuth(session.authUrl);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _redirecting = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _signOut() async {
    await ref.read(authServiceProvider).signOut();
    ref.read(authRevisionProvider.notifier).state++;
    if (mounted) Navigator.of(context).pop();
  }

  Widget _languageMenu(AppStrings strings) {
    final current = ref.watch(localeProvider);
    return PopupMenuButton<AppLanguage>(
      tooltip: strings.selectLanguage,
      icon: const Icon(Icons.language),
      onSelected: (lang) => ref.read(localeProvider.notifier).setLanguage(lang),
      itemBuilder: (context) => AppLanguage.values
          .map(
            (lang) => PopupMenuItem(
              value: lang,
              child: Row(
                children: [
                  if (lang == current)
                    const Icon(Icons.check, size: 18)
                  else
                    const SizedBox(width: 18),
                  const SizedBox(width: 8),
                  Text(lang.label),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authServiceProvider);
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.login),
        actions: [
          _languageMenu(strings),
          if (auth.isAuthenticated)
            TextButton(onPressed: _signOut, child: Text(strings.signOut)),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 56, color: Color(0xFF66F7FF)),
              const SizedBox(height: 20),
              Text(
                strings.signInWithLogtoHint,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFB8BED2),
                  height: 1.5,
                  fontSize: 15,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red.shade400),
                ),
              ],
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _redirecting ? null : _startLogin,
                icon: _redirecting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login),
                label: Text(strings.signInWithLogto),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
