import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/saleor_config.dart';

/// 轻量 GraphQL 客户端，对接 Saleor POST /graphql/ 端点
class GraphQLClient {
  GraphQLClient({required this.apiUrl, this.accessToken});

  static const requestTimeout = Duration(seconds: 30);

  String apiUrl;
  String? accessToken;

  Future<Map<String, dynamic>> query(
    String document, {
    Map<String, dynamic>? variables,
  }) {
    return _request(document, variables: variables);
  }

  Future<Map<String, dynamic>> mutate(
    String document, {
    Map<String, dynamic>? variables,
  }) {
    return _request(document, variables: variables);
  }

  Future<Map<String, dynamic>> _request(
    String document, {
    Map<String, dynamic>? variables,
  }) async {
    apiUrl = SaleorConfig.normalizeApiUrl(apiUrl);
    Object? lastError;

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await _post(document, variables: variables);
      } on HandshakeException catch (e) {
        lastError = e;
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 600));
          continue;
        }
        throw GraphQLException(_sslErrorMessage());
      } on TlsException catch (e) {
        lastError = e;
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 600));
          continue;
        }
        throw GraphQLException(_sslErrorMessage());
      } on SocketException catch (e) {
        lastError = e;
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 600));
          continue;
        }
        rethrow;
      } on GraphQLException {
        rethrow;
      } catch (e) {
        lastError = e;
        if (_isTransientNetworkError(e) && attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 600));
          continue;
        }
        rethrow;
      }
    }

    throw GraphQLException('$lastError');
  }

  bool _isTransientNetworkError(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('handshake') ||
        text.contains('certificate') ||
        text.contains('hostname mismatch') ||
        text.contains('connection reset');
  }

  String _sslErrorMessage() =>
      'SSL 证书校验失败（域名与证书不匹配）。'
      '请在设置中确认 API 地址为 ${SaleorConfig.defaultApiUrl}，'
      '不要使用 www 前缀或旧域名。';

  Future<Map<String, dynamic>> _post(
    String document, {
    Map<String, dynamic>? variables,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (accessToken != null && accessToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $accessToken';
    }

    final response = await http
        .post(
          Uri.parse(apiUrl),
          headers: headers,
          body: jsonEncode({
            'query': document,
            if (variables != null) 'variables': variables,
          }),
        )
        .timeout(
          requestTimeout,
          onTimeout: () => throw GraphQLException('请求超时，请检查网络连接'),
        );

    if (response.statusCode != 200) {
      String detail = response.body;
      try {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final errors = body['errors'] as List<dynamic>?;
        if (errors != null && errors.isNotEmpty) {
          detail = errors
              .map((e) => e['message'] as String? ?? e.toString())
              .join('; ');
        }
      } catch (_) {
        detail = response.reasonPhrase ?? response.body;
      }
      throw GraphQLException('HTTP ${response.statusCode}: $detail');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (body['errors'] != null) {
      final errors = body['errors'] as List;
      final message = errors
          .map((e) => e['message'] as String? ?? e.toString())
          .join('; ');
      throw GraphQLException(message);
    }

    return body['data'] as Map<String, dynamic>? ?? {};
  }
}

class GraphQLException implements Exception {
  GraphQLException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Token 刷新失败、登录已失效
class SessionExpiredException implements Exception {
  SessionExpiredException([this.message = 'session_expired']);
  final String message;

  @override
  String toString() => message;
}
