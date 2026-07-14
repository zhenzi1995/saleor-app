import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:logto_dart_sdk/logto_dart_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ignore: implementation_imports
import 'package:logto_dart_sdk/src/modules/logto_storage_strategy.dart';

import '../config/logto_config.dart';
import '../config/saleor_config.dart';
import '../core/auth_service.dart';
import '../core/logto_prefs_storage.dart';
import '../core/logto_web_auth.dart';
import '../core/web_logto_callback.dart';
import '../core/graphql_client.dart';
import '../models/market.dart';
import '../models/order_inquiry_draft.dart';
import '../models/user.dart';
import '../services/saleor_repository.dart';
import 'locale_provider.dart';

final apiUrlProvider = StateProvider<String>(
  (ref) => SaleorConfig.defaultApiUrl,
);
final channelProvider = StateProvider<String>(
  (ref) => SaleorConfig.defaultChannel,
);

/// 切换市场时递增，供商品页等按最新 channel 刷新
final channelRevisionProvider = StateProvider<int>((ref) => 0);
/// 固定市场列表（美国 / 日本 / 欧洲）
final marketsProvider = Provider<List<Market>>(
  (ref) => SaleorConfig.markets,
);

final marketsListProvider = Provider<List<Market>>(
  (ref) => ref.watch(marketsProvider),
);

final currentMarketProvider = Provider<Market>((ref) {
  final channel = ref.watch(channelProvider);
  return ref.watch(marketsListProvider).firstWhere(
    (market) => market.channel == channel,
    orElse: () => Market(
      channel: channel,
      label: channel,
      countryCode: '',
      currencyCode: '',
    ),
  );
});
final bridgeBaseUrlProvider = StateProvider<String>(
  (ref) => SaleorConfig.defaultBridgeBaseUrl,
);
final graphQLClientProvider = Provider<GraphQLClient>((ref) {
  final apiUrl = ref.watch(apiUrlProvider);
  return GraphQLClient(apiUrl: apiUrl);
});

/// 登录/登出后递增，触发依赖 auth 状态的 UI 刷新
final authRevisionProvider = StateProvider<int>((ref) => 0);

/// 打开登录页时递增，强制客服 WebView 释放键盘焦点（macOS）
final chatWebViewSuspendProvider = StateProvider<int>((ref) => 0);

/// 登录页打开期间直接把客服 WebView 从 Widget 树移除，避免 macOS PlatformView 抢键盘焦点
final chatWebViewSuspendedProvider = StateProvider<bool>((ref) => false);

/// 从订单列表发起咨询时，切换到指定底部 Tab（如客服 Tab = 2）
final homeTabRequestProvider = StateProvider<int?>((ref) => null);

/// 订单咨询预填草稿（进入客服 Tab 后显示在输入栏）
final orderInquiryDraftProvider = StateProvider<OrderInquiryDraft?>((ref) => null);

final httpClientProvider = Provider<http.Client>((ref) => http.Client());

final logtoStorageProvider = Provider<LogtoStorageStrategy>((ref) {
  return PreferencesLogtoStorage();
});

final logtoClientProvider = Provider<LogtoClient>((ref) {
  return LogtoClient(
    config: LogtoConfig(
      endpoint: LogtoAppConfig.endpoint,
      appId: LogtoAppConfig.appId,
      scopes: [LogtoUserScope.email.value],
    ),
    storageProvider: ref.watch(logtoStorageProvider),
    httpClient: ref.watch(httpClientProvider),
  );
});

/// 内存中保持同一 AuthService 实例，避免 GraphQL 客户端重建时丢失 token
final _authServiceHolderProvider = Provider<AuthService>((ref) {
  final auth = AuthService(
    ref.read(graphQLClientProvider),
    ref.read(logtoClientProvider),
    ref.read(httpClientProvider),
    ref.read(logtoStorageProvider),
  );
  auth.onAuthStateChanged = () {
    ref.read(authRevisionProvider.notifier).state++;
  };
  return auth;
});

final authServiceProvider = Provider<AuthService>((ref) {
  ref.watch(authRevisionProvider);
  final auth = ref.read(_authServiceHolderProvider);
  auth.bindClient(ref.watch(graphQLClientProvider));
  return auth;
});

final repositoryProvider = Provider<SaleorRepository>((ref) {
  final repo = SaleorRepository(
    ref.watch(graphQLClientProvider),
    ref.watch(authServiceProvider),
  );
  repo.channel = ref.watch(channelProvider);
  repo.languageCode = SaleorConfig.languageCodeFor(ref.watch(localeProvider));
  return repo;
});

final bootstrapProvider = FutureProvider<void>((ref) async {
  Future<void> run() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString('saleor_api_url');
    final savedChannel = prefs.getString('saleor_channel');
    final savedBridge = prefs.getString('saleor_bridge_base_url');
    if (savedUrl != null && savedUrl.isNotEmpty) {
      final apiUrl = _normalizeApiUrl(savedUrl);
      ref.read(apiUrlProvider.notifier).state = apiUrl;
      if (apiUrl != savedUrl) {
        await prefs.setString('saleor_api_url', apiUrl);
      }
    }
    if (savedChannel != null && savedChannel.isNotEmpty) {
      var normalized = _normalizeChannel(savedChannel);
      if (!SaleorConfig.markets.any((m) => m.channel == normalized)) {
        normalized = SaleorConfig.defaultChannel;
      }
      ref.read(channelProvider.notifier).state = normalized;
      if (normalized != savedChannel) {
        await prefs.setString('saleor_channel', normalized);
      }
    }
    if (savedBridge != null && savedBridge.isNotEmpty) {
      final bridge = _normalizeBridgeBaseUrl(savedBridge);
      ref.read(bridgeBaseUrlProvider.notifier).state = bridge;
      if (bridge != savedBridge) {
        await prefs.setString('saleor_bridge_base_url', bridge);
      }
    }
    await ref.read(localeProvider.notifier).loadFromStorage();
    final auth = ref.read(authServiceProvider);

    try {
      final handled = await tryCompleteWebLogtoCallback(auth);
      if (handled) {
        ref.read(authRevisionProvider.notifier).state++;
      }
    } catch (_) {
      await auth.signOut();
      ref.read(authRevisionProvider.notifier).state++;
    }

    await auth.loadFromStorage();
    ref.read(authRevisionProvider.notifier).state++;
    // 预热 Logto OIDC 配置，登录页可更快打开
    unawaited(warmLogtoOidcConfig(ref.read(httpClientProvider)));
    if (auth.isAuthenticated) {
      try {
        await ref
            .read(repositoryProvider)
            .fetchMe()
            .timeout(const Duration(seconds: 10));
      } catch (e) {
        // 启动时仅尝试 refresh，不轻易 signOut，避免登录态闪烁
        if (e is SessionExpiredException ||
            AuthService.isAuthError(e.toString())) {
          try {
            final refreshed = await auth
                .refreshToken()
                .timeout(const Duration(seconds: 8), onTimeout: () => false);
            if (!refreshed) {
              await auth.signOut();
              ref.read(authRevisionProvider.notifier).state++;
            }
          } catch (_) {
            await auth.signOut();
            ref.read(authRevisionProvider.notifier).state++;
          }
        }
      }
    }
  }

  try {
    await run().timeout(const Duration(seconds: 18));
  } on TimeoutException {
    await ref.read(localeProvider.notifier).loadFromStorage();
    try {
      await ref
          .read(authServiceProvider)
          .loadFromStorage()
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }
});

final shopProvider = FutureProvider((ref) async {
  await ref.watch(bootstrapProvider.future);
  return ref.read(repositoryProvider).fetchShop();
});

final meProvider = FutureProvider<SaleorUser?>((ref) async {
  ref.watch(authRevisionProvider);
  await ref.watch(bootstrapProvider.future);
  final auth = ref.watch(authServiceProvider);
  if (!auth.isAuthenticated) return null;
  return ref.read(repositoryProvider).fetchMe();
});

final categoriesProvider = FutureProvider((ref) async {
  await ref.watch(bootstrapProvider.future);
  return ref.read(repositoryProvider).fetchCategories();
});

String _normalizeApiUrl(String url) => SaleorConfig.normalizeApiUrl(url);

/// 旧版 App 内置 slug → Saleor 后台真实 slug
String _normalizeChannel(String channel) {
  const legacy = {
    'us-store': 'channel-us',
    'eu-store': 'channel-eu',
    'japan-store': 'channel-jp',
  };
  return legacy[channel] ?? channel;
}

String _normalizeBridgeBaseUrl(String url) {
  final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
  if (trimmed == 'http://localhost:8787' ||
      trimmed == 'http://127.0.0.1:8787') {
    return SaleorConfig.defaultBridgeBaseUrl;
  }
  return trimmed;
}
