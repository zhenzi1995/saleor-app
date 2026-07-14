import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/graphql_client.dart';
import '../models/product.dart';
import '../models/review.dart';

class ReviewService {
  const ReviewService({required this.bridgeBaseUrl});

  final String bridgeBaseUrl;

  String get _base => bridgeBaseUrl.replaceAll(RegExp(r'/+$'), '');

  Future<ProductReviewsResult> fetchProductReviews(
    String productId, {
    int first = 10,
    int offset = 0,
  }) async {
    final uri = Uri.parse(
      '$_base/app/products/${Uri.encodeComponent(productId)}/reviews',
    ).replace(queryParameters: {'first': '$first', 'offset': '$offset'});
    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw GraphQLException(_formatHttpError(response));
    }
    return ProductReviewsResult.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<ProductReview> submitReview({
    required Product product,
    required int rating,
    required String content,
    required String accessToken,
  }) async {
    final uri = Uri.parse(
      '$_base/app/products/${Uri.encodeComponent(product.id)}/reviews',
    );
    final response = await http.post(
      uri,
      headers: {
        'content-type': 'application/json',
        'authorization': 'Bearer $accessToken',
      },
      body: jsonEncode({
        'productSlug': product.slug,
        'productName': product.name,
        'rating': rating,
        'content': content,
      }),
    );
    if (response.statusCode != 201) {
      throw GraphQLException(_formatHttpError(response));
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return ProductReview.fromJson(json['review'] as Map<String, dynamic>);
  }

  String _formatHttpError(http.Response response) {
    try {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final error = json['error'] as String?;
      if (error == 'login_required' || error == 'invalid_saleor_token') {
        return '请先登录后再评价';
      }
      if (error == 'review_already_exists') {
        return '你已经评价过这个商品';
      }
      if (error == 'purchase_required') {
        return '请购买商品后再评价';
      }
      if (error != null && error.isNotEmpty) return error;
    } catch (_) {}
    return '评论服务错误: HTTP ${response.statusCode}';
  }
}
