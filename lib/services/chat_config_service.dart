import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/chatwoot_config.dart';
import '../core/graphql_client.dart';
import '../models/chat_config.dart';

class ChatConfigService {
  ChatConfigService({required this.bridgeBaseUrl});

  final String bridgeBaseUrl;

  Future<ChatConfig> fetchConfig({
    required String email,
    String? saleorUserId,
    String? name,
  }) async {
    Object? lastError;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        return await _fetchConfigOnce(
          email: email,
          saleorUserId: saleorUserId,
          name: name,
        );
      } catch (e) {
        lastError = e;
        if (!_isRetryable(e) || attempt == 2) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 700 * (attempt + 1)));
      }
    }
    throw lastError ?? GraphQLException('连接客服服务失败');
  }

  static String buildEmbedUrl({
    required String bridgeBaseUrl,
    required String email,
    String? saleorUserId,
    String? name,
  }) {
    final base = bridgeBaseUrl.replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base/app/chat-embed').replace(
      queryParameters: {
        'email': email.trim().toLowerCase(),
        if (saleorUserId != null && saleorUserId.isNotEmpty)
          'saleorUserId': saleorUserId,
        if (name != null && name.isNotEmpty) 'name': name,
      },
    ).toString();
  }

  static bool isRetryableError(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('429') ||
        text.contains('502') ||
        text.contains('503') ||
        text.contains('rate') ||
        text.contains('timeout') ||
        text.contains('connection') ||
        text.contains('website_token');
  }

  /// App 内直接加载 Chatwoot，不依赖中间服务 embed 页
  static ChatConfig buildLocalConfig({
    required String email,
    String? name,
  }) {
    final normalized = email.trim().toLowerCase();
    return ChatConfig(
      chatwootBaseUrl: ChatwootConfig.baseUrl,
      websiteToken: ChatwootConfig.websiteToken,
      identifier: normalized,
      email: normalized,
      name: name?.trim().isNotEmpty == true ? name!.trim() : normalized,
      widgetUrl:
          '${ChatwootConfig.baseUrl}/widget?website_token=${ChatwootConfig.websiteToken}',
      widgetValid: true,
    );
  }

  /// 仅使用 App 内 Chatwoot 脚本配置，不请求中间服务
  static ChatConfig resolveChatConfig({
    required String email,
    String? name,
  }) {
    return buildLocalConfig(email: email, name: name);
  }

  bool _isRetryable(Object error) => isRetryableError(error);

  Future<ChatConfig> _fetchConfigOnce({
    required String email,
    String? saleorUserId,
    String? name,
  }) async {
    final base = bridgeBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/app/chat-config').replace(
      queryParameters: {
        'email': email,
        if (saleorUserId != null && saleorUserId.isNotEmpty)
          'saleorUserId': saleorUserId,
        if (name != null && name.isNotEmpty) 'name': name,
      },
    );

    final response = await http.get(uri).timeout(
      GraphQLClient.requestTimeout,
      onTimeout: () => throw GraphQLException('连接客服服务超时，请稍后重试'),
    );
    if (response.statusCode != 200) {
      throw GraphQLException(
        _formatHttpError(response.statusCode, uri, response.body),
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final config = _applyScriptDefaults(ChatConfig.fromJson(json));
    if (!config.isValid) {
      throw GraphQLException(
        '中间服务未配置 CHATWOOT_WEBSITE_TOKEN，请在 middleware/.env 填写 Website Inbox Token',
      );
    }
    return config;
  }

  /// 强制使用收件箱脚本中的 Chatwoot 地址与 Token
  static ChatConfig _applyScriptDefaults(ChatConfig config) {
    return ChatConfig(
      chatwootBaseUrl: ChatwootConfig.baseUrl,
      websiteToken: ChatwootConfig.websiteToken,
      identifier: config.identifier,
      email: config.email,
      name: config.name,
      identifierHash: config.identifierHash,
      conversationId: config.conversationId,
      widgetUrl:
          '${ChatwootConfig.baseUrl}/widget?website_token=${ChatwootConfig.websiteToken}',
      chatEmbedUrl: config.chatEmbedUrl,
      widgetValid: true,
      widgetError: config.widgetError,
      sessionWarning: config.sessionWarning,
    );
  }

  /// 中间服务若仍返回 localhost 嵌入页，改用 App 配置的 bridge 地址。
  static String normalizeEmbedUrl(String? embedUrl, String bridgeBaseUrl) {
    if (embedUrl == null || embedUrl.isEmpty) return '';
    try {
      final uri = Uri.parse(embedUrl);
      final bridge = Uri.parse(bridgeBaseUrl.replaceAll(RegExp(r'/+$'), ''));
      if (uri.host == 'localhost' || uri.host == '127.0.0.1') {
        return uri
            .replace(
              scheme: bridge.scheme,
              host: bridge.host,
              port: bridge.hasPort ? bridge.port : uri.port,
            )
            .toString();
      }
    } catch (_) {}
    return embedUrl;
  }

  static String _formatHttpError(int status, Uri uri, String body) {
    final isHtml = body.contains('<html') || body.contains('<!DOCTYPE');
    if (status == 404) {
      return '中间服务未找到 (404)\n'
          '请求: $uri\n\n'
          '请确认：\n'
          '1. 在 middleware 目录执行 npm start\n'
          '2. App 设置里「客服中间服务地址」填 http://188.165.254.15:8787\n'
          '3. 生产环境需先把中间服务部署到 HTTPS 域名';
    }
    if (isHtml || body.length > 180) {
      return '获取客服配置失败: HTTP $status\n请求: $uri';
    }
    return '获取客服配置失败: HTTP $status\n$body';
  }

  static const hideChatwootBrandingCss = r'''
.woot-widget--footer__powered-by,
a[href*="chatwoot"], [class*="branding"], .footer, .powered-by,
[class*="Branding"], .footer-wrap, .chat-footer--branding,
[class*="powered"] {
  display: none !important;
  visibility: hidden !important;
  height: 0 !important;
  pointer-events: none !important;
}
''';

  /// 直接向 Chatwoot Widget 页 postMessage，绑定用户身份
  static String buildWidgetIdentityScript(ChatConfig config) {
    final user = <String, String>{
      if ((config.email ?? '').isNotEmpty) 'email': config.email!,
      if ((config.name ?? '').isNotEmpty) 'name': config.name!,
      if ((config.identifierHash ?? '').isNotEmpty)
        'identifier_hash': config.identifierHash!,
    };
    final payload = jsonEncode({
      'event': 'set-user',
      'identifier': config.identifier,
      'user': user,
    });
    final messageJs = jsonEncode('chatwoot-widget:$payload');

    return '''
(function () {
  var msg = $messageJs;
  var done = false;
  function send() {
    if (done) return true;
    try {
      window.postMessage(msg, '*');
      return true;
    } catch (e) { return false; }
  }
  send();
  var tries = 0;
  var timer = setInterval(function () {
    tries += 1;
    send();
    if (tries >= 40) clearInterval(timer);
  }, 250);
})();
''';
  }

  /// 在 SDK 宿主页加载后注入，绑定用户身份以恢复历史会话
  static String buildSetUserScript(ChatConfig config) {
    String esc(String? value) {
      if (value == null || value.isEmpty) return '';
      return value
          .replaceAll('\\', '\\\\')
          .replaceAll("'", "\\'")
          .replaceAll('\n', '\\n')
          .replaceAll('\r', '');
    }

    final identifier = esc(config.identifier);
    final email = esc(config.email);
    final name = esc(config.name);
    final hash = esc(config.identifierHash);

    final userFields = <String>[
      if (email.isNotEmpty) "email: '$email'",
      if (name.isNotEmpty) "name: '$name'",
      if (hash.isNotEmpty) "identifier_hash: '$hash'",
    ].join(', ');

    return '''
(function() {
  var done = false;
  function bindUser() {
    if (done || !window.\$chatwoot) return false;
    try {
      window.\$chatwoot.setUser('$identifier', { $userFields });
      window.\$chatwoot.toggle('open');
      done = true;
      return true;
    } catch (e) { return false; }
  }
  bindUser();
  window.addEventListener('chatwoot:ready', bindUser, { once: true });
  var tries = 0;
  var timer = setInterval(function () {
    tries += 1;
    bindUser();
    if (done || tries >= 40) clearInterval(timer);
  }, 250);
})();
''';
  }

  /// SDK 在 chatwoot:ready 时先 setUser 再打开，避免匿名访客（如 divine-sun-452）
  static String buildWidgetHtml(
    ChatConfig config, {
    bool freshSession = false,
    bool notifyParent = false,
  }) {
    final baseUrl = config.chatwootBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final user = <String, String>{
      if ((config.email ?? '').isNotEmpty) 'email': config.email!,
      if ((config.name ?? '').isNotEmpty) 'name': config.name!,
      if ((config.identifierHash ?? '').isNotEmpty)
        'identifier_hash': config.identifierHash!,
    };

    final baseUrlJs = jsonEncode(baseUrl);
    final tokenJs = jsonEncode(config.websiteToken);
    final identifierJs = jsonEncode(config.identifier);
    final userJs = jsonEncode(user);
    final notifyParentJs = notifyParent ? 'true' : 'false';
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <style>
    html, body { margin: 0; padding: 0; height: 100%; background: #090911; }
    #status { padding: 24px; text-align: center; color: #b8bed2; font-family: sans-serif; }
  </style>
</head>
<body>
  <div id="status">正在连接客服...</div>
  <script>
    var BASE_URL = $baseUrlJs;
    var TOKEN = $tokenJs;
    var IDENTIFIER = $identifierJs;
    var USER = $userJs;
    var ready = false;

    function notify(msg) {
      try {
        if ($notifyParentJs && window.parent && window.parent !== window) {
          window.parent.postMessage(msg, '*');
          return;
        }
        if (window.FlutterChat && window.FlutterChat.postMessage) {
          window.FlutterChat.postMessage(msg);
        }
      } catch (e) {}
    }

    function polish() {
      $widgetInjectScript
    }

    function bindAndOpen() {
      if (ready || !window.\$chatwoot || !IDENTIFIER) return;
      ready = true;
      document.getElementById('status').style.display = 'none';
      window.\$chatwoot.setUser(IDENTIFIER, USER);
      window.\$chatwoot.toggle('open');
      polish();
      notify('ready');
    }

    window.chatwootSettings = {
      position: 'right',
      type: 'standard',
      launcherTitle: '',
      hideMessageBubble: true,
    };
    window.addEventListener('chatwoot:ready', bindAndOpen);

    (function (d, t) {
      var g = d.createElement(t), s = d.getElementsByTagName(t)[0];
      g.src = BASE_URL + '/packs/js/sdk.js';
      g.async = true;
      g.onerror = function () {
        document.getElementById('status').textContent = '客服脚本加载失败';
        notify('sdk_error');
      };
      s.parentNode.insertBefore(g, s);
      g.onload = function () {
        window.chatwootSDK.run({ websiteToken: TOKEN, baseUrl: BASE_URL });
      };
    })(document, 'script');
  </script>
</body>
</html>
''';
  }

  static const widgetInjectScript = r'''
(function() {
  if (!document.getElementById('cw-custom-style')) {
    var style = document.createElement('style');
    style.id = 'cw-custom-style';
    style.textContent = [
      '.woot-widget--footer__powered-by, a[href*="chatwoot"], [class*="branding"],',
      '.footer, .powered-by, [class*="Branding"], .footer-wrap,',
      '.chat-footer--branding, [class*="powered"]',
      '{ display: none !important; visibility: hidden !important;',
      'height: 0 !important; pointer-events: none !important; }',
      '.woot--bubble-holder, .woot-widget-bubble',
      '{ display: none !important; visibility: hidden !important;',
      'height: 0 !important; pointer-events: none !important; }',
      '#cw-widget-holder, #cw-widget-holder.woot-widget-holder,',
      '#cw-widget-holder.woot--hide, #chatwoot_live_chat_widget',
      '{ position: fixed !important; inset: 0 !important; top: 0 !important;',
      'right: 0 !important; bottom: 0 !important; left: 0 !important;',
      'width: 100vw !important; height: 100vh !important;',
      'max-width: none !important; max-height: none !important;',
      'min-width: 0 !important; min-height: 0 !important;',
      'border: 0 !important; border-radius: 0 !important;',
      'box-shadow: none !important; display: block !important;',
      'opacity: 1 !important; visibility: visible !important;',
      'transform: none !important; z-index: 2147483647 !important; }',
      '#cw-widget-holder iframe { width: 100% !important; height: 100% !important;',
      'min-height: 100% !important; max-height: none !important; }',
      '.header, .conversation-header, .header-wrap, .header-actions,',
      '.back-button, .back-btn, button.go-back, [class*="back-button"]',
      '{ display: none !important; }'
    ].join(' ');
    document.head.appendChild(style);
  }
  var nodes = document.querySelectorAll('a, button, div[role="button"], span');
  for (var i = 0; i < nodes.length; i++) {
    var text = (nodes[i].textContent || '').trim();
    if (text.indexOf('开始会话') >= 0 || text.indexOf('Start conversation') >= 0) {
      nodes[i].click();
      break;
    }
  }
})();
''';
}
