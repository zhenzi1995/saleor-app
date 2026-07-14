import 'money.dart';

class CheckoutLine {
  const CheckoutLine({
    required this.id,
    required this.variantId,
    required this.productName,
    required this.variantName,
    required this.quantity,
    this.thumbnailUrl,
    this.unitPrice,
    this.totalPrice,
  });

  final String id;
  final String variantId;
  final String productName;
  final String variantName;
  final int quantity;
  final String? thumbnailUrl;
  final Money? unitPrice;
  final Money? totalPrice;

  factory CheckoutLine.fromJson(Map<String, dynamic> json) {
    final variant = json['variant'] as Map<String, dynamic>? ?? {};
    final product = variant['product'] as Map<String, dynamic>? ?? {};
    return CheckoutLine(
      id: json['id'] as String,
      variantId: variant['id'] as String? ?? '',
      productName: product['name'] as String? ?? variant['name'] as String? ?? '',
      variantName: variant['name'] as String? ?? '',
      quantity: json['quantity'] as int? ?? 0,
      thumbnailUrl: (product['thumbnail'] as Map<String, dynamic>?)?['url'] as String?,
      unitPrice: Money.fromJson(json['unitPrice']?['gross'] as Map<String, dynamic>?),
      totalPrice: Money.fromJson(json['totalPrice']?['gross'] as Map<String, dynamic>?),
    );
  }
}

class ShippingMethodOption {
  const ShippingMethodOption({
    required this.id,
    required this.name,
    required this.price,
    this.active = true,
  });

  final String id;
  final String name;
  final Money price;
  final bool active;

  factory ShippingMethodOption.fromJson(Map<String, dynamic> json) {
    final priceJson = json['price'];
    Map<String, dynamic>? priceMap;
    if (priceJson is Map<String, dynamic>) {
      priceMap = priceJson['gross'] as Map<String, dynamic>? ?? priceJson;
    }
    return ShippingMethodOption(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      active: json['active'] as bool? ?? true,
      price: Money.fromJson(priceMap),
    );
  }
}

class PaymentGatewayOption {
  const PaymentGatewayOption({required this.id, required this.name});

  final String id;
  final String name;

  factory PaymentGatewayOption.fromJson(Map<String, dynamic> json) {
    return PaymentGatewayOption(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
    );
  }
}

class Checkout {
  const Checkout({
    required this.id,
    this.email,
    this.lines = const [],
    this.subtotal,
    this.shippingPrice,
    this.total,
    this.isShippingRequired = false,
    this.shippingMethods = const [],
    this.paymentGateways = const [],
    this.selectedShippingMethodId,
  });

  final String id;
  final String? email;
  final List<CheckoutLine> lines;
  final Money? subtotal;
  final Money? shippingPrice;
  final Money? total;
  final bool isShippingRequired;
  final List<ShippingMethodOption> shippingMethods;
  final List<PaymentGatewayOption> paymentGateways;
  final String? selectedShippingMethodId;

  int get totalQuantity => lines.fold(0, (sum, line) => sum + line.quantity);

  factory Checkout.fromJson(Map<String, dynamic> json) {
    final delivery = json['deliveryMethod'] as Map<String, dynamic>?;
    return Checkout(
      id: json['id'] as String,
      email: json['email'] as String?,
      lines: (json['lines'] as List<dynamic>?)
              ?.map((l) => CheckoutLine.fromJson(l as Map<String, dynamic>))
              .toList() ??
          [],
      subtotal: Money.fromJson(json['subtotalPrice']?['gross'] as Map<String, dynamic>?),
      shippingPrice: Money.fromJson(json['shippingPrice']?['gross'] as Map<String, dynamic>?),
      total: Money.fromJson(json['totalPrice']?['gross'] as Map<String, dynamic>?),
      isShippingRequired: json['isShippingRequired'] as bool? ?? false,
      shippingMethods: (json['shippingMethods'] as List<dynamic>?)
              ?.map((m) => ShippingMethodOption.fromJson(m as Map<String, dynamic>))
              .toList() ??
          [],
      paymentGateways: (json['availablePaymentGateways'] as List<dynamic>?)
              ?.map((g) => PaymentGatewayOption.fromJson(g as Map<String, dynamic>))
              .toList() ??
          [],
      selectedShippingMethodId: delivery?['id'] as String?,
    );
  }
}

class PaymentResult {
  const PaymentResult({
    this.transactionId,
    this.eventType,
    this.message,
    this.orderId,
    this.orderNumber,
  });

  final String? transactionId;
  final String? eventType;
  final String? message;
  final String? orderId;
  final String? orderNumber;
}
