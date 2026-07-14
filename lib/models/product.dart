import 'money.dart';
import '../utils/description_parser.dart';

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.thumbnailUrl,
    this.categoryName,
    this.isAvailable = true,
    this.price,
    this.maxPrice,
    this.variants = const [],
    this.mediaUrls = const [],
  });

  final String id;
  final String name;
  final String slug;
  final String? description;
  final String? thumbnailUrl;
  final String? categoryName;
  final bool isAvailable;
  final Money? price;
  final Money? maxPrice;
  final List<ProductVariant> variants;
  final List<String> mediaUrls;

  factory Product.fromJson(Map<String, dynamic> json) {
    final pricing = json['pricing'] as Map<String, dynamic>?;
    final range = pricing?['priceRange'] as Map<String, dynamic>?;
    return Product(
      id: json['id'] as String,
      name: _translatedValue(json, 'name') ?? '',
      slug: json['slug'] as String? ?? '',
      description: parseRichText(
        _translatedValue(json, 'description') ?? json['description'] as String?,
      ),
      thumbnailUrl:
          (json['thumbnail'] as Map<String, dynamic>?)?['url'] as String?,
      categoryName: _translatedValue(
        json['category'] as Map<String, dynamic>?,
        'name',
      ),
      isAvailable: json['isAvailable'] as bool? ?? true,
      price: Money.fromJson(range?['start']?['gross'] as Map<String, dynamic>?),
      maxPrice: Money.fromJson(
        range?['stop']?['gross'] as Map<String, dynamic>?,
      ),
      variants:
          (json['variants'] as List<dynamic>?)
              ?.map((v) => ProductVariant.fromJson(v as Map<String, dynamic>))
              .toList() ??
          [],
      mediaUrls:
          (json['media'] as List<dynamic>?)
              ?.map((m) => (m as Map<String, dynamic>)['url'] as String?)
              .whereType<String>()
              .toList() ??
          [],
    );
  }

  String get priceLabel {
    if (price == null) return '—';
    if (maxPrice != null && maxPrice!.amount != price!.amount) {
      return '${price!.formatted} – ${maxPrice!.formatted}';
    }
    return price!.formatted;
  }

  List<ProductVariant> get purchasableVariants {
    if (!isAvailable) return const [];
    return variants.where((variant) => variant.isPurchasable).toList();
  }

  bool get canPurchase => purchasableVariants.isNotEmpty;
}

class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.name,
    this.sku,
    this.quantityAvailable,
    this.price,
  });

  final String id;
  final String name;
  final String? sku;
  final int? quantityAvailable;
  final Money? price;

  bool get isPurchasable => quantityAvailable == null || quantityAvailable! > 0;

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    return ProductVariant(
      id: json['id'] as String,
      name: _translatedValue(json, 'name') ?? '',
      sku: json['sku'] as String?,
      quantityAvailable: json['quantityAvailable'] as int?,
      price: Money.fromJson(
        (json['pricing'] as Map<String, dynamic>?)?['price']?['gross']
            as Map<String, dynamic>?,
      ),
    );
  }
}

String? _translatedValue(Map<String, dynamic>? json, String field) {
  if (json == null) return null;
  final translated =
      (json['translation'] as Map<String, dynamic>?)?[field] as String?;
  if (translated != null && translated.trim().isNotEmpty) return translated;
  return json[field] as String?;
}
