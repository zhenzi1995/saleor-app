class ProductReview {
  const ProductReview({
    required this.id,
    required this.productId,
    required this.rating,
    required this.content,
    required this.status,
    required this.createdAt,
    this.userName,
    this.userEmail,
  });

  final String id;
  final String productId;
  final int rating;
  final String content;
  final String status;
  final DateTime createdAt;
  final String? userName;
  final String? userEmail;

  factory ProductReview.fromJson(Map<String, dynamic> json) {
    return ProductReview(
      id: json['id'] as String? ?? '',
      productId: json['productId'] as String? ?? '',
      rating: json['rating'] as int? ?? 0,
      content: json['content'] as String? ?? '',
      status: json['status'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      userName: json['userName'] as String?,
      userEmail: json['userEmail'] as String?,
    );
  }
}

class ProductReviewSummary {
  const ProductReviewSummary({
    required this.totalCount,
    required this.averageRating,
  });

  final int totalCount;
  final double averageRating;

  factory ProductReviewSummary.fromJson(Map<String, dynamic> json) {
    return ProductReviewSummary(
      totalCount: json['totalCount'] as int? ?? 0,
      averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0,
    );
  }
}

class ProductReviewsResult {
  const ProductReviewsResult({
    required this.reviews,
    required this.summary,
    required this.hasNextPage,
  });

  final List<ProductReview> reviews;
  final ProductReviewSummary summary;
  final bool hasNextPage;

  factory ProductReviewsResult.fromJson(Map<String, dynamic> json) {
    return ProductReviewsResult(
      reviews:
          (json['reviews'] as List<dynamic>?)
              ?.map(
                (item) => ProductReview.fromJson(item as Map<String, dynamic>),
              )
              .toList() ??
          const [],
      summary: ProductReviewSummary.fromJson(
        json['summary'] as Map<String, dynamic>? ?? const {},
      ),
      hasNextPage:
          (json['pageInfo'] as Map<String, dynamic>?)?['hasNextPage']
              as bool? ??
          false,
    );
  }
}
