import '../config/saleor_config.dart';
import '../core/graphql_client.dart';
import '../graphql/mutations.dart';
import '../graphql/queries.dart';
import '../models/checkout.dart';

class CheckoutRepository {
  CheckoutRepository(this._client);

  final GraphQLClient _client;
  String channel = SaleorConfig.defaultChannel;
  String languageCode = 'ZH_HANS';

  Future<Checkout> createCheckout({List<Map<String, dynamic>>? lines}) async {
    final input = <String, dynamic>{
      'channel': channel,
      'languageCode': languageCode,
    };
    if (lines != null) input['lines'] = lines;

    final data = await _client.mutate(
      checkoutCreateMutation,
      variables: {'input': input},
    );
    return _parseCheckoutResult(data, 'checkoutCreate');
  }

  Future<Checkout?> fetchCheckout(String id) async {
    final data = await _client.query(checkoutQuery, variables: {'id': id});
    final checkout = data['checkout'] as Map<String, dynamic>?;
    if (checkout == null) return null;
    return Checkout.fromJson(checkout);
  }

  Future<Checkout> addLines(
    String checkoutId,
    String variantId,
    int quantity,
  ) async {
    final data = await _client.mutate(
      checkoutLinesAddMutation,
      variables: {
        'id': checkoutId,
        'lines': [
          {'variantId': variantId, 'quantity': quantity},
        ],
      },
    );
    return _parseCheckoutResult(data, 'checkoutLinesAdd');
  }

  Future<Checkout> updateLine(
    String checkoutId,
    String lineId,
    int quantity,
  ) async {
    final data = await _client.mutate(
      checkoutLinesUpdateMutation,
      variables: {
        'id': checkoutId,
        'lines': [
          {'lineId': lineId, 'quantity': quantity},
        ],
      },
    );
    return _parseCheckoutResult(data, 'checkoutLinesUpdate');
  }

  Future<Checkout> removeLine(String checkoutId, String lineId) async {
    final data = await _client.mutate(
      checkoutLinesDeleteMutation,
      variables: {
        'id': checkoutId,
        'linesIds': [lineId],
      },
    );
    return _parseCheckoutResult(data, 'checkoutLinesDelete');
  }

  Future<Checkout> updateEmail(String checkoutId, String email) async {
    final data = await _client.mutate(
      checkoutEmailUpdateMutation,
      variables: {'id': checkoutId, 'email': email},
    );
    return _parseCheckoutResult(data, 'checkoutEmailUpdate');
  }

  Future<Checkout> updateShippingAddress(
    String checkoutId,
    Map<String, dynamic> address,
  ) async {
    final data = await _client.mutate(
      checkoutShippingAddressUpdateMutation,
      variables: {'id': checkoutId, 'address': address},
    );
    return _parseCheckoutResult(data, 'checkoutShippingAddressUpdate');
  }

  Future<Checkout> updateBillingAddress(
    String checkoutId,
    Map<String, dynamic> address,
  ) async {
    final data = await _client.mutate(
      checkoutBillingAddressUpdateMutation,
      variables: {'id': checkoutId, 'address': address},
    );
    return _parseCheckoutResult(data, 'checkoutBillingAddressUpdate');
  }

  Future<Checkout> updateDeliveryMethod(
    String checkoutId,
    String methodId,
  ) async {
    final data = await _client.mutate(
      checkoutDeliveryMethodUpdateMutation,
      variables: {'id': checkoutId, 'deliveryMethodId': methodId},
    );
    return _parseCheckoutResult(data, 'checkoutDeliveryMethodUpdate');
  }

  Future<PaymentResult> initializePayment(
    String checkoutId,
    String gatewayId,
  ) async {
    final data = await _client.mutate(
      transactionInitializeMutation,
      variables: {'id': checkoutId, 'gatewayId': gatewayId},
    );
    final result = data['transactionInitialize'] as Map<String, dynamic>? ?? {};
    _throwIfErrors(result['errors'] as List<dynamic>?);

    final transaction = result['transaction'] as Map<String, dynamic>?;
    final event = result['transactionEvent'] as Map<String, dynamic>?;
    return PaymentResult(
      transactionId: transaction?['id'] as String?,
      eventType: event?['type'] as String?,
      message: event?['message'] as String?,
    );
  }

  Future<PaymentResult> completeCheckout(String checkoutId) async {
    final data = await _client.mutate(
      checkoutCompleteMutation,
      variables: {'id': checkoutId},
    );
    final result = data['checkoutComplete'] as Map<String, dynamic>? ?? {};
    _throwIfErrors(result['errors'] as List<dynamic>?);

    final order = result['order'] as Map<String, dynamic>?;
    return PaymentResult(
      orderId: order?['id'] as String?,
      orderNumber: order?['number'] as String?,
      eventType: order?['status'] as String?,
    );
  }

  Checkout _parseCheckoutResult(Map<String, dynamic> data, String key) {
    final result = data[key] as Map<String, dynamic>? ?? {};
    _throwIfErrors(result['errors'] as List<dynamic>?);
    final checkout = result['checkout'] as Map<String, dynamic>?;
    if (checkout == null) throw GraphQLException('Checkout 操作失败');
    return Checkout.fromJson(checkout);
  }

  void _throwIfErrors(List<dynamic>? errors) {
    if (errors == null || errors.isEmpty) return;
    throw GraphQLException(
      errors.map((e) => e['message'] as String? ?? e.toString()).join('; '),
    );
  }
}
