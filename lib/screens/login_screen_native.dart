import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../core/logto_web_auth.dart';
import '../l10n/app_strings.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../navigation/app_navigator.dart';
import '../utils/app_messenger.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  WebViewController? _controller;
  bool _loginStarted = false;
  bool _mounting = false;
  bool _pageLoading = false;
  bool _completing = false;
  String? _error;
  late final StateController<bool> _chatWebViewSuspended;
  late final StateController<int> _chatWebViewSuspendRevision;

  @override
  void initState() {
    super.initState();
    _chatWebViewSuspended = ref.read(chatWebViewSuspendedProvider.notifier);
    _chatWebViewSuspendRevision = ref.read(chatWebViewSuspendProvider.notifier);

    final auth = ref.read(authServiceProvider);
    if (auth.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(true);
      });
    }
  }

  @override
  void dispose() {
    _controller = null;
    Future<void>(() {
      _chatWebViewSuspended.state = false;
    });
    super.dispose();
  }

  Future<void> _startLogin() async {
    if (_loginStarted || _mounting || _completing) return;
    setState(() {
      _loginStarted = true;
      _error = null;
    });
    await _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _mounting = true;
      _pageLoading = true;
      _error = null;
      _controller = null;
    });

    try {
      final auth = ref.read(authServiceProvider);
      if (auth.isAuthenticated) {
        if (mounted) Navigator.of(context).pop(true);
        return;
      }

      _chatWebViewSuspended.state = true;
      _chatWebViewSuspendRevision.state++;

      final session = await auth.beginWebSignIn();

      late final PlatformWebViewControllerCreationParams params;
      if (WebViewPlatform.instance is WebKitWebViewPlatform) {
        params = WebKitWebViewControllerCreationParams(
          allowsInlineMediaPlayback: true,
          mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
        );
      } else {
        params = const PlatformWebViewControllerCreationParams();
      }

      final controller = WebViewController.fromPlatformCreationParams(params)
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onNavigationRequest: _onNavigationRequest,
            onPageStarted: (_) {
              if (!mounted || _completing) return;
              setState(() => _pageLoading = false);
            },
            onProgress: (progress) {
              if (!mounted || _completing) return;
              if (progress >= 20 && _pageLoading) {
                setState(() => _pageLoading = false);
              }
            },
            onPageFinished: (_) {
              if (!mounted || _completing) return;
              setState(() => _pageLoading = false);
            },
            onWebResourceError: (error) {
              if (!mounted || _completing) return;
              setState(() {
                _mounting = false;
                _pageLoading = false;
                _error = error.description.isNotEmpty
                    ? error.description
                    : ref.read(stringsProvider).loginWebViewFailed;
              });
            },
          ),
        )
        ..loadRequest(session.authUrl);

      if (!mounted) return;
      setState(() {
        _controller = controller;
        _mounting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _mounting = false;
        _pageLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<NavigationDecision> _onNavigationRequest(NavigationRequest request) async {
    if (!isLogtoCallbackUrl(request.url)) {
      return NavigationDecision.navigate;
    }
    if (_completing) return NavigationDecision.prevent;

    setState(() => _completing = true);
    try {
      final auth = ref.read(authServiceProvider);
      await auth.completeWebSignIn(request.url);
      ref.read(authRevisionProvider.notifier).state++;
      if (mounted) {
        final strings = ref.read(stringsProvider);
        final message = strings.loggedInAs(auth.email ?? '');
        Navigator.of(context).pop(true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          appNavigatorKey.currentContext?.showAppSuccess(message);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _completing = false;
          _error = e.toString();
        });
      }
    }
    return NavigationDecision.prevent;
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

  Widget _buildLoginPrompt(AppStrings strings) {
    return Center(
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
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _startLogin,
              icon: const Icon(Icons.login),
              label: Text(strings.signInWithLogto),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(AppStrings strings) {
    if (!_loginStarted) {
      return _buildLoginPrompt(strings);
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                style: TextStyle(color: Colors.red.shade400),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _bootstrap,
                child: Text(strings.retry),
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller;
    if (controller == null || _mounting) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      children: [
        SizedBox.expand(child: WebViewWidget(controller: controller)),
        if (_completing)
          const ColoredBox(
            color: Color(0x88070711),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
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
        bottom: _loginStarted && _pageLoading && !_mounting && _error == null
            ? const PreferredSize(
                preferredSize: Size.fromHeight(3),
                child: LinearProgressIndicator(minHeight: 3),
              )
            : null,
      ),
      body: _buildBody(strings),
    );
  }
}
