import '../l10n/app_strings.dart';
import '../models/market.dart';

/// Saleor API 配置
/// 文档: https://docs.saleor.io/api-usage/overview
class SaleorConfig {
  /// 自建 Saleor 后台（Dashboard: https://lynkvape.com/dashboard）
  static const defaultApiUrl = 'https://lynkvape.com/graphql/';

  /// 默认销售渠道 slug（须与 Saleor 后台 Channel slug 一致）
  static const defaultChannel = 'channel-us';

  /// 固定市场：美国、日本、欧洲（不再从 API 动态拉取）
  static const markets = <Market>[
    Market(
      channel: 'channel-us',
      label: 'United States',
      countryCode: 'US',
      currencyCode: 'USD',
    ),
    Market(
      channel: 'channel-jp',
      label: 'Japan',
      countryCode: 'JP',
      currencyCode: 'JPY',
    ),
    Market(
      channel: 'channel-eu',
      label: 'Europe',
      countryCode: 'EU',
      currencyCode: 'EUR',
    ),
  ];

  @Deprecated('Use SaleorConfig.markets')
  static List<Market> get fallbackMarkets => markets;

  /// Saleor GraphQL 的语言枚举。映射应用语言到 Saleor LanguageCodeEnum。
  /// 文档: https://docs.saleor.io/api-reference/enums/language-code-enum
  static String languageCodeFor(AppLanguage lang) => switch (lang) {
    AppLanguage.zh => 'ZH_HANS',
    AppLanguage.en => 'EN',
    AppLanguage.ja => 'JA',
  };

  /// Saleor ↔ Chatwoot 中间服务
  static const defaultBridgeBaseUrl = 'http://188.165.254.15:8787';

  /// 统一 API 域名，避免 www / 旧域名导致 SSL 证书与主机名不匹配
  static String normalizeApiUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return defaultApiUrl;

    Uri uri;
    try {
      uri = Uri.parse(trimmed);
    } catch (_) {
      return defaultApiUrl;
    }

    var host = uri.host.toLowerCase();
    if (host == 'www.lynkvape.com' ||
        host == 'lynkhex.top' ||
        host.contains('demo.saleor.io') ||
        host.contains('vercel.saleor.cloud')) {
      host = 'lynkvape.com';
    }

    var path = uri.path;
    if (!path.contains('graphql')) {
      path = path.endsWith('/') ? '${path}graphql/' : '$path/graphql/';
    } else if (!path.endsWith('/')) {
      path = '$path/';
    }

    return Uri(scheme: 'https', host: host, path: path).toString();
  }
}
