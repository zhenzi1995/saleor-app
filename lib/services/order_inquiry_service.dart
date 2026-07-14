import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/graphql_client.dart';
import '../models/order_inquiry_draft.dart';

class OrderInquiryService {
  OrderInquiryService({required this.bridgeBaseUrl});

  final String bridgeBaseUrl;

  String get _base => bridgeBaseUrl.replaceAll(RegExp(r'/+$'), '');

  Future<OrderInquiryPrepareResult> prepare({
    required String orderId,
    required String email,
    String? name,
  }) async {
    final uri = Uri.parse('$_base/app/order-inquiry');
    final response = await http.post(
      uri,
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'orderId': orderId,
        'email': email,
        if (name != null && name.isNotEmpty) 'name': name,
      }),
    );

    if (response.statusCode != 200) {
      throw GraphQLException(_formatError(response.statusCode, uri, response.body));
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    return OrderInquiryPrepareResult.fromJson(json);
  }

  Future<void> sendMessage({
    required String email,
    required int conversationId,
    required String content,
  }) async {
    final uri = Uri.parse('$_base/app/order-inquiry/message');
    final response = await http.post(
      uri,
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'conversationId': conversationId,
        'content': content,
      }),
    );

    if (response.statusCode != 200) {
      throw GraphQLException(_formatError(response.statusCode, uri, response.body));
    }
  }

  String _formatError(int status, Uri uri, String body) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final error = json['error'];
      if (error is String && error.isNotEmpty) return error;
    } catch (_) {}
    if (body.length > 180) {
      return '订单咨询失败: HTTP $status';
    }
    return '订单咨询失败: HTTP $status\n$body';
  }
}
