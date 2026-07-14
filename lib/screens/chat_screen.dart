import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../models/chat_config.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../services/chat_config_service.dart';
import '../services/order_inquiry_service.dart';
import '../utils/app_messenger.dart';
import '../widgets/chatwoot_web_embed.dart';
import '../widgets/common_widgets.dart';
import '../utils/open_login.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    this.embedded = false,
    this.active = true,
  });

  /// 作为底部 Tab 嵌入时不再套一层 Scaffold
  final bool embedded;

  /// IndexedStack 中未显示的 Tab 在 macOS 上初始化 WebView 会黑屏，需等可见后再加载
  final bool active;

  @override
  ConsumerState<ChatScreen> createState() => ChatScreenState();
}

class ChatScreenState extends ConsumerState<ChatScreen> {
  WebViewController? _controller;
  String? _webHtml;
  String? _webEmbedKey;
  bool _loading = true;
  String? _error;
  Timer? _connectTimeout;
  String? _lastChatUserKey;
  bool _chatReady = false;
  bool _bootstrapping = false;
  int _autoRetryCount = 0;
  static const _maxAutoRetries = 3;
  final _inquiryController = TextEditingController();
  bool _sendingInquiry = false;
  String? _inquiryDraftKey;

  @override
  void dispose() {
    _connectTimeout?.cancel();
    _inquiryController.dispose();
    super.dispose();
  }

  void _syncInquiryDraft() {
    final draft = ref.read(orderInquiryDraftProvider);
    final key = draft == null ? null : '${draft.orderId}:${draft.draftText}';
    if (key == _inquiryDraftKey) return;
    _inquiryDraftKey = key;
    if (draft == null) {
      _inquiryController.clear();
      return;
    }
    _inquiryController.text = draft.draftText;
    _inquiryController.selection = TextSelection.collapsed(
      offset: _inquiryController.text.length,
    );
  }

  Future<void> _sendInquiryDraft() async {
    final strings = ref.read(stringsProvider);
    final draft = ref.read(orderInquiryDraftProvider);
    if (draft == null || _sendingInquiry) return;

    final content = _inquiryController.text.trim();
    if (content.isEmpty || content == draft.draftText.trim()) {
      if (!mounted) return;
      context.showAppMessage(strings.addQuestionBeforeSend);
      return;
    }

    final auth = ref.read(authServiceProvider);
    final email = auth.email;
    if (email == null || email.isEmpty) return;

    setState(() => _sendingInquiry = true);
    try {
      await OrderInquiryService(
        bridgeBaseUrl: ref.read(bridgeBaseUrlProvider),
      ).sendMessage(
        email: email,
        conversationId: draft.conversationId,
        content: content,
      );
      ref.read(orderInquiryDraftProvider.notifier).state = null;
      _inquiryDraftKey = null;
      if (mounted) {
        context.showAppMessage(strings.inquirySent);
        reload();
      }
    } catch (e) {
      if (mounted) {
        context.showAppMessage(strings.sendFailed('$e'));
      }
    } finally {
      if (mounted) setState(() => _sendingInquiry = false);
    }
  }

  Widget _buildOrderInquiryBar() {
    final strings = ref.watch(stringsProvider);
    final draft = ref.watch(orderInquiryDraftProvider);
    if (draft == null) return const SizedBox.shrink();

    return Material(
      color: const Color(0xFF12121E),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFF202033))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.receipt_long_outlined, size: 16, color: Color(0xFF55F0A6)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    strings.consultOrderDraft('${draft.orderNumber}'),
                    style: const TextStyle(
                      color: Color(0xFF55F0A6),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: strings.cancel,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  onPressed: _sendingInquiry
                      ? null
                      : () {
                          ref.read(orderInquiryDraftProvider.notifier).state = null;
                          _inquiryDraftKey = null;
                          _inquiryController.clear();
                        },
                  icon: const Icon(Icons.close, size: 18, color: Color(0xFF9EA3B8)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _inquiryController,
              enabled: !_sendingInquiry,
              minLines: 2,
              maxLines: 4,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: strings.addYourQuestion,
                hintStyle: const TextStyle(color: Color(0xFF6B7085)),
                filled: true,
                fillColor: const Color(0xFF090911),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF2A2A40)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF55F0A6)),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF2A2A40)),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _sendingInquiry ? null : _sendInquiryDraft,
                icon: _sendingInquiry
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send, size: 18),
                label: Text(_sendingInquiry ? strings.sending : strings.sendToSupport),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
    }
  }

  @override
  void didUpdateWidget(ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_controller == null) _bootstrap();
      });
    }
  }

  /// macOS 上隐藏的 WebView 仍会抢占键盘，导致登录页无法输入
  void _releaseWebView() {
    _clearConnectTimeout();
    if (!mounted) return;
    if (_controller != null || _webHtml != null) {
      setState(() {
        _controller = null;
        _webHtml = null;
        _webEmbedKey = null;
        _loading = true;
        _error = null;
      });
    }
  }

  void _clearConnectTimeout() {
    _connectTimeout?.cancel();
    _connectTimeout = null;
  }

  Future<void> _clearChatwootSiteData(WebViewController controller) async {
    await WebViewCookieManager().clearCookies();
    await controller.clearCache();
    await controller.clearLocalStorage();
  }

  void _startConnectTimeout() {
    _clearConnectTimeout();
    // 仅关闭 Flutter 遮罩，不再二次 loadRequest 避免页面闪烁
    _connectTimeout = Timer(const Duration(seconds: 8), () {
      if (mounted && _loading) _onChatReady();
    });
  }

  void _onChatReady() {
    if (_chatReady) return;
    _chatReady = true;
    _autoRetryCount = 0;
    _clearConnectTimeout();
    if (mounted && _loading) setState(() => _loading = false);
  }

  bool _shouldAutoRetry(Object? error, {int? statusCode}) {
    if (_autoRetryCount >= _maxAutoRetries) return false;
    if (statusCode == 429 || statusCode == 502 || statusCode == 503) return true;
    if (error == null) return false;
    return ChatConfigService.isRetryableError(error);
  }

  Future<void> _scheduleAutoRetry({Object? error, int? statusCode}) async {
    if (!_shouldAutoRetry(error, statusCode: statusCode)) return;
    _autoRetryCount++;
    final delay = Duration(milliseconds: 900 * _autoRetryCount);
    await Future<void>.delayed(delay);
    if (!mounted) return;
    await _bootstrap(force: true);
  }

  Future<ChatConfig> _resolveChatConfig() async {
    final auth = ref.read(authServiceProvider);
    final user = await ref.read(meProvider.future);
    final email = (user?.email ?? auth.email ?? '').trim().toLowerCase();
    if (email.isEmpty) {
      throw Exception('无法读取账号邮箱');
    }

    return ChatConfigService.resolveChatConfig(
      email: email,
      name: user?.displayName,
    );
  }

  Future<void> _bootstrap({bool force = false}) async {
    if (_bootstrapping) return;

    try {
      await ref.read(bootstrapProvider.future);
      final auth = ref.read(authServiceProvider);
      if (!auth.isAuthenticated) {
        _lastChatUserKey = null;
        if (mounted) {
          setState(() {
            _loading = false;
            _error = 'login_required';
            _controller = null;
            _webHtml = null;
            _webEmbedKey = null;
          });
        }
        return;
      }

      final authEmail = (auth.email ?? '').trim().toLowerCase();
      if (!force &&
          (_controller != null || _webHtml != null) &&
          _lastChatUserKey == authEmail &&
          _error == null) {
        if (mounted && _loading) setState(() => _loading = false);
        return;
      }

      _bootstrapping = true;
      _clearConnectTimeout();
      setState(() {
        _loading = true;
        _error = null;
        if (force) {
          _controller = null;
          _webHtml = null;
          _webEmbedKey = null;
        }
      });

      final config = await _resolveChatConfig();
      final email = (auth.email ?? '').trim().toLowerCase();
      final chatUserKey = email;
      final shouldClearSiteData =
          _lastChatUserKey != null && _lastChatUserKey != chatUserKey;
      final replaceEmbed =
          force || (_controller == null && _webHtml == null) ||
          _lastChatUserKey != chatUserKey;
      _lastChatUserKey = chatUserKey;
      _chatReady = false;

      if (replaceEmbed && mounted) {
        setState(() {
          _controller = null;
          _webHtml = null;
          _webEmbedKey = null;
        });
      }

      if (!replaceEmbed && (_controller != null || _webHtml != null)) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      if (kIsWeb) {
        if (!mounted) return;
        setState(() {
          _webHtml = ChatConfigService.buildWidgetHtml(
            config,
            notifyParent: true,
          );
          _webEmbedKey = 'chatwoot-$chatUserKey';
          _loading = true;
          _error = null;
        });
        _startConnectTimeout();
        return;
      }

      late final PlatformWebViewControllerCreationParams params;
      if (WebViewPlatform.instance is WebKitWebViewPlatform) {
        params = WebKitWebViewControllerCreationParams(
          allowsInlineMediaPlayback: true,
          mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
        );
      } else {
        params = const PlatformWebViewControllerCreationParams();
      }

      final controller = WebViewController.fromPlatformCreationParams(params);
      if (shouldClearSiteData) {
        await _clearChatwootSiteData(controller);
      }
      controller
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..addJavaScriptChannel(
          'FlutterChat',
          onMessageReceived: (message) {
            if (message.message == 'ready') _onChatReady();
          },
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {},
            onWebResourceError: (error) {
              if (!mounted || !_loading) return;
              _clearConnectTimeout();
              if (_shouldAutoRetry(error.description)) {
                _scheduleAutoRetry(error: error.description);
                return;
              }
              setState(() {
                _loading = false;
                _error = error.description.isNotEmpty
                    ? error.description
                    : ref.read(stringsProvider).chatLoadFailed;
              });
            },
            onHttpError: (error) {
              if (!mounted || !_loading) return;
              _clearConnectTimeout();
              final code = error.response?.statusCode;
              if (_shouldAutoRetry(null, statusCode: code)) {
                _scheduleAutoRetry(statusCode: code);
                return;
              }
              setState(() {
                _loading = false;
                _error = ref.read(stringsProvider).chatUnavailable(
                  '${code ?? '?'}',
                );
              });
            },
          ),
        )
        ..loadHtmlString(
          ChatConfigService.buildWidgetHtml(config),
          baseUrl: config.chatwootBaseUrl,
        );

      if (!mounted) return;
      setState(() {
        _controller = controller;
        _loading = true;
        _error = null;
      });
      _startConnectTimeout();
    } catch (e) {
      if (!mounted) return;
      if (_shouldAutoRetry(e)) {
        await _scheduleAutoRetry(error: e);
        return;
      }
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    } finally {
      _bootstrapping = false;
    }
  }

  void reload() => _bootstrap(force: true);

  Widget _buildBody() {
    final strings = ref.watch(stringsProvider);
    if (_error == 'login_required') {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.support_agent_outlined, size: 48),
            const SizedBox(height: 12),
            Text(strings.chatLoginRequired),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                final ok = await openLoginScreen(context, ref);
                if (ok == true) {
                  ref.invalidate(meProvider);
                  ref.read(authRevisionProvider.notifier).state++;
                  await _bootstrap();
                }
              },
              child: Text(strings.goLogin),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off, size: 48, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFB8BED2),
                  height: 1.45,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _bootstrap,
                icon: const Icon(Icons.refresh),
                label: Text(strings.retry),
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller;
    final webHtml = _webHtml;
    final webEmbedKey = _webEmbedKey;
    if (controller == null && webHtml == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildOrderInquiryBar(),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (webHtml != null && webEmbedKey != null)
                SizedBox.expand(
                  child: ChatwootWebEmbed(
                    html: webHtml,
                    embedKey: webEmbedKey,
                    onReady: _onChatReady,
                  ),
                )
              else if (controller != null)
                SizedBox.expand(child: WebViewWidget(controller: controller)),
              if (_loading)
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xFF090911),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          Text(
                            strings.connectingSupport,
                            style: const TextStyle(color: Color(0xFFB8BED2)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(orderInquiryDraftProvider, (_, __) {
      if (mounted) {
        _syncInquiryDraft();
        setState(() {});
      }
    });
    _syncInquiryDraft();

    ref.listen(authRevisionProvider, (previous, next) {
      if (previous == next || !widget.active) return;
      final auth = ref.read(authServiceProvider);
      final key = (auth.email ?? '').trim().toLowerCase();
      if (key.isEmpty || key != _lastChatUserKey) {
        _bootstrap(force: true);
      }
    });
    ref.listen(chatWebViewSuspendProvider, (previous, next) {
      if (previous != next) _releaseWebView();
    });

    final strings = ref.watch(stringsProvider);
    final body = NeonPage(child: _buildBody());
    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.chatTitle),
        actions: [
          IconButton(
            tooltip: strings.refresh,
            onPressed: _bootstrap,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: body,
    );
  }
}
