import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/saleor_config.dart';
import '../core/auth_service.dart';
import '../core/graphql_client.dart';
import '../graphql/mutations.dart';
import '../graphql/queries.dart';
import '../models/address.dart';
import '../models/market.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/shop.dart';
import '../models/user.dart';

class PaginatedResult<T> {
  const PaginatedResult({
    required this.items,
    required this.hasNextPage,
    this.endCursor,
    this.totalCount,
  });

  final List<T> items;
  final bool hasNextPage;
  final String? endCursor;
  final int? totalCount;
}

class SaleorRepository {
  SaleorRepository(this._client, this._auth);

  final GraphQLClient _client;
  final AuthService _auth;
  String channel = SaleorConfig.defaultChannel;
  String languageCode = 'ZH_HANS';

  Future<Map<String, dynamic>> _query(
    String document, {
    Map<String, dynamic>? variables,
  }) {
    return withAuthRetry(
      _auth,
      _client,
      () => _client.query(document, variables: variables),
    );
  }

  Future<ShopInfo> fetchShop() async {
    final data = await _query(shopQuery);
    final shop = data['shop'] as Map<String, dynamic>? ?? {};
    return ShopInfo.fromJson(shop, null);
  }

  /// 从 Saleor 拉取可用 Channel；无权限时尝试中间服务代理。
  Future<List<Market>> fetchChannels({String? bridgeBaseUrl}) async {
    final direct = await _fetchChannelsFromGraphql();
    if (direct.isNotEmpty) return direct;

    if (bridgeBaseUrl != null && bridgeBaseUrl.trim().isNotEmpty) {
      final bridged = await _fetchChannelsFromBridge(bridgeBaseUrl);
      if (bridged.isNotEmpty) return bridged;
    }
    return const [];
  }

  Future<List<Market>> _fetchChannelsFromGraphql() async {
    try {
      final data = await _client.query(channelsQuery);
      return _parseChannelList(data['channels']);
    } on GraphQLException {
      return const [];
    }
  }

  Future<List<Market>> _fetchChannelsFromBridge(String bridgeBaseUrl) async {
    final base = bridgeBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final response = await http.get(Uri.parse('$base/app/channels'));
    if (response.statusCode != 200) return const [];

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return _parseChannelList(body['channels']);
  }

  List<Market> _parseChannelList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .where((item) => (item as Map<String, dynamic>)['isActive'] != false)
        .map((item) => Market.fromChannelJson(item as Map<String, dynamic>))
        .where((market) => market.channel.isNotEmpty)
        .toList();
  }

  Future<SaleorUser?> fetchMe() async {
    final data = await _query(meQuery);
    final me = data['me'] as Map<String, dynamic>?;
    if (me == null) return null;
    return SaleorUser.fromJson(me);
  }

  Future<SaleorUser> updateAccount({
    String? firstName,
    String? lastName,
  }) async {
    final input = <String, dynamic>{};
    if (firstName != null) input['firstName'] = firstName;
    if (lastName != null) input['lastName'] = lastName;

    final data = await withAuthRetry(
      _auth,
      _client,
      () => _client.mutate(
        accountUpdateMutation,
        variables: {'input': input},
      ),
    );
    return _parseUserResult(data, 'accountUpdate');
  }

  Future<UserAddress> createAddress(
    Map<String, dynamic> input, {
    bool setDefault = true,
  }) async {
    final data = await withAuthRetry(
      _auth,
      _client,
      () => _client.mutate(
        accountAddressCreateMutation,
        variables: {
          'input': input,
          if (setDefault) 'type': 'SHIPPING',
        },
      ),
    );
    return _parseAddressResult(data, 'accountAddressCreate');
  }

  Future<UserAddress> updateAddress(
    String id,
    Map<String, dynamic> input,
  ) async {
    final data = await withAuthRetry(
      _auth,
      _client,
      () => _client.mutate(
        accountAddressUpdateMutation,
        variables: {'id': id, 'input': input},
      ),
    );
    return _parseAddressResult(data, 'accountAddressUpdate');
  }

  Future<void> deleteAddress(String id) async {
    final data = await withAuthRetry(
      _auth,
      _client,
      () => _client.mutate(
        accountAddressDeleteMutation,
        variables: {'id': id},
      ),
    );
    final result = data['accountAddressDelete'] as Map<String, dynamic>?;
    _throwIfErrors(result?['errors'] as List<dynamic>?);
  }

  Future<void> setDefaultShippingAddress(String id) async {
    final data = await withAuthRetry(
      _auth,
      _client,
      () => _client.mutate(
        accountSetDefaultAddressMutation,
        variables: {'id': id, 'type': 'SHIPPING'},
      ),
    );
    final result = data['accountSetDefaultAddress'] as Map<String, dynamic>?;
    _throwIfErrors(result?['errors'] as List<dynamic>?);
  }

  SaleorUser _parseUserResult(Map<String, dynamic> data, String key) {
    final result = data[key] as Map<String, dynamic>?;
    _throwIfErrors(result?['errors'] as List<dynamic>?);
    final user = result?['user'] as Map<String, dynamic>?;
    if (user == null) throw GraphQLException('更新资料失败');
    return SaleorUser.fromJson(user);
  }

  UserAddress _parseAddressResult(Map<String, dynamic> data, String key) {
    final result = data[key] as Map<String, dynamic>?;
    _throwIfErrors(result?['errors'] as List<dynamic>?);
    final address = result?['address'] as Map<String, dynamic>?;
    if (address == null) throw GraphQLException('地址操作失败');
    return UserAddress.fromJson(address);
  }

  void _throwIfErrors(List<dynamic>? errors) {
    if (errors == null || errors.isEmpty) return;
    throw GraphQLException(
      errors.map((e) => e['message'] as String? ?? '未知错误').join('; '),
    );
  }

  Future<PaginatedResult<Product>> fetchProducts({
    int first = 20,
    String? after,
    String? search,
    String? categoryId,
  }) async {
    final filter = <String, dynamic>{};
    if (search != null && search.isNotEmpty) {
      filter['search'] = search;
    }
    if (categoryId != null && categoryId.isNotEmpty) {
      filter['categories'] = [categoryId];
    }

    final data = await _query(
      productsQuery,
      variables: {
        'first': first,
        'after': after,
        'channel': channel,
        'languageCode': languageCode,
        'filter': filter.isEmpty ? null : filter,
      },
    );
    final connection = data['products'] as Map<String, dynamic>? ?? {};
    return _parseConnection(connection, (node) => Product.fromJson(node));
  }

  Future<Product?> fetchProduct(String slug) async {
    final data = await _query(
      productDetailQuery,
      variables: {
        'slug': slug,
        'channel': channel,
        'languageCode': languageCode,
      },
    );
    final product = data['product'] as Map<String, dynamic>?;
    if (product == null) return null;
    return Product.fromJson(product);
  }

  Future<PaginatedResult<Order>> fetchOrders({
    int first = 20,
    String? after,
  }) async {
    final data = await _query(
      myOrdersQuery,
      variables: {'first': first, 'after': after},
    );
    final me = data['me'] as Map<String, dynamic>?;
    if (me == null) {
      return const PaginatedResult(
        items: [],
        hasNextPage: false,
      );
    }
    final connection = me['orders'] as Map<String, dynamic>? ?? {};
    return _parseConnection(connection, (node) => Order.fromJson(node));
  }

  Future<Order?> fetchOrder(String id) async {
    final data = await _query(orderDetailQuery, variables: {'id': id});
    final order = data['order'] as Map<String, dynamic>?;
    if (order == null) return null;
    return Order.fromJson(order);
  }

  Future<PaginatedResult<SaleorUser>> fetchCustomers({
    int first = 20,
    String? after,
    String? search,
  }) async {
    final data = await _query(
      customersQuery,
      variables: {
        'first': first,
        'after': after,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    final connection = data['customers'] as Map<String, dynamic>? ?? {};
    return _parseConnection(connection, (node) => SaleorUser.fromJson(node));
  }

  /// 检查当前用户是否购买了指定商品（在任意一笔订单中有该商品即视为已购买）
  Future<bool> hasPurchasedProduct(String productId) async {
    if (!_auth.isAuthenticated) return false;
    try {
      String? cursor;
      bool hasNext = true;
      while (hasNext) {
        final result = await fetchOrders(after: cursor);
        for (final order in result.items) {
          for (final line in order.lines) {
            if (line.productId == productId) return true;
          }
        }
        hasNext = result.hasNextPage;
        cursor = result.endCursor;
      }
    } catch (_) {
      // 查询失败时保守处理，不阻塞评价流程（服务端还会二次校验）
    }
    return false;
  }

  Future<List<Category>> fetchCategories() async {
    final data = await _query(categoriesQuery, variables: {'first': 20});
    final connection = data['categories'] as Map<String, dynamic>? ?? {};
    return (connection['edges'] as List<dynamic>?)
            ?.map(
              (e) => Category.fromJson(
                (e as Map<String, dynamic>)['node'] as Map<String, dynamic>,
              ),
            )
            .toList() ??
        [];
  }

  PaginatedResult<T> _parseConnection<T>(
    Map<String, dynamic> connection,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final edges = connection['edges'] as List<dynamic>? ?? [];
    final pageInfo = connection['pageInfo'] as Map<String, dynamic>? ?? {};
    return PaginatedResult(
      items: edges
          .map(
            (e) => fromJson(
              (e as Map<String, dynamic>)['node'] as Map<String, dynamic>,
            ),
          )
          .toList(),
      hasNextPage: pageInfo['hasNextPage'] as bool? ?? false,
      endCursor: pageInfo['endCursor'] as String?,
      totalCount: connection['totalCount'] as int?,
    );
  }
}
