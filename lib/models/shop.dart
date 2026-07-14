import '../utils/description_parser.dart';

class ShopInfo {
  const ShopInfo({
    required this.name,
    this.description,
    this.headerText,
    this.domainUrl,
    this.channels = const [],
  });

  final String name;
  final String? description;
  final String? headerText;
  final String? domainUrl;
  final List<Channel> channels;

  factory ShopInfo.fromJson(Map<String, dynamic> shop, List<dynamic>? channels) {
    return ShopInfo(
      name: shop['name'] as String? ?? 'Saleor Store',
      description: parseRichText(shop['description'] as String?),
      headerText: shop['headerText'] as String?,
      domainUrl: (shop['domain'] as Map<String, dynamic>?)?['url'] as String?,
      channels: channels
              ?.map((c) => Channel.fromJson(c as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class Channel {
  const Channel({
    required this.slug,
    required this.name,
    this.isActive = true,
    this.currencyCode,
  });

  final String slug;
  final String name;
  final bool isActive;
  final String? currencyCode;

  factory Channel.fromJson(Map<String, dynamic> json) {
    return Channel(
      slug: json['slug'] as String? ?? '',
      name: json['name'] as String? ?? '',
      isActive: json['isActive'] as bool? ?? true,
      currencyCode: json['currencyCode'] as String?,
    );
  }
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.slug,
    this.productCount = 0,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String slug;
  final int productCount;
  final String? imageUrl;

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      productCount:
          (json['products'] as Map<String, dynamic>?)?['totalCount'] as int? ?? 0,
      imageUrl:
          (json['backgroundImage'] as Map<String, dynamic>?)?['url'] as String?,
    );
  }
}
