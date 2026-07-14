import 'money.dart';

class Order {
  const Order({
    required this.id,
    required this.number,
    required this.status,
    required this.created,
    this.userEmail,
    this.isPaid = false,
    this.paymentStatus,
    this.total,
    this.lines = const [],
    this.shippingAddress,
    this.subtotal,
    this.shippingPrice,
    this.events = const [],
  });

  final String id;
  final String number;
  final String status;
  final String created;
  final String? userEmail;
  final bool isPaid;
  final String? paymentStatus;
  final Money? total;
  final List<OrderLine> lines;
  final OrderAddress? shippingAddress;
  final Money? subtotal;
  final Money? shippingPrice;
  final List<OrderEvent> events;

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as String,
      number: json['number'] as String? ?? '',
      status: json['status'] as String? ?? '',
      created: json['created'] as String? ?? '',
      userEmail: json['userEmail'] as String?,
      isPaid: json['isPaid'] as bool? ?? false,
      paymentStatus: json['paymentStatus'] as String?,
      total: Money.fromJson(json['total']?['gross'] as Map<String, dynamic>?),
      subtotal: Money.fromJson(json['subtotal']?['gross'] as Map<String, dynamic>?),
      shippingPrice:
          Money.fromJson(json['shippingPrice']?['gross'] as Map<String, dynamic>?),
      lines: (json['lines'] as List<dynamic>?)
              ?.map((l) => OrderLine.fromJson(l as Map<String, dynamic>))
              .toList() ??
          [],
      shippingAddress: json['shippingAddress'] != null
          ? OrderAddress.fromJson(json['shippingAddress'] as Map<String, dynamic>)
          : null,
      events: (json['events'] as List<dynamic>?)
              ?.map((e) => OrderEvent.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class OrderLine {
  const OrderLine({
    required this.id,
    required this.productName,
    required this.quantity,
    this.variantName,
    this.unitPrice,
    this.thumbnailUrl,
    this.productId,
    this.productSlug,
  });

  final String id;
  final String productName;
  final String? variantName;
  final int quantity;
  final Money? unitPrice;
  final String? thumbnailUrl;
  final String? productId;
  final String? productSlug;

  factory OrderLine.fromJson(Map<String, dynamic> json) {
    final variant = json['variant'] as Map<String, dynamic>?;
    final product = variant?['product'] as Map<String, dynamic>?;
    return OrderLine(
      id: json['id'] as String? ?? '',
      productName: json['productName'] as String? ?? '',
      variantName: json['variantName'] as String?,
      quantity: json['quantity'] as int? ?? 0,
      unitPrice:
          Money.fromJson(json['unitPrice']?['gross'] as Map<String, dynamic>?),
      thumbnailUrl:
          (json['thumbnail'] as Map<String, dynamic>?)?['url'] as String?,
      productId: product?['id'] as String?,
      productSlug: product?['slug'] as String?,
    );
  }
}

class OrderAddress {
  const OrderAddress({
    this.firstName,
    this.lastName,
    this.streetAddress1,
    this.streetAddress2,
    this.city,
    this.postalCode,
    this.country,
    this.phone,
  });

  final String? firstName;
  final String? lastName;
  final String? streetAddress1;
  final String? streetAddress2;
  final String? city;
  final String? postalCode;
  final String? country;
  final String? phone;

  factory OrderAddress.fromJson(Map<String, dynamic> json) {
    return OrderAddress(
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      streetAddress1: json['streetAddress1'] as String?,
      streetAddress2: json['streetAddress2'] as String?,
      city: json['city'] as String?,
      postalCode: json['postalCode'] as String?,
      country: (json['country'] as Map<String, dynamic>?)?['country'] as String?,
      phone: json['phone'] as String?,
    );
  }

  String get fullName => [firstName, lastName].whereType<String>().join(' ');
  String get oneLine =>
      [streetAddress1, city, country].whereType<String>().join(', ');
}

class OrderEvent {
  const OrderEvent({required this.date, required this.type, this.message});

  final String date;
  final String type;
  final String? message;

  factory OrderEvent.fromJson(Map<String, dynamic> json) {
    return OrderEvent(
      date: json['date'] as String? ?? '',
      type: json['type'] as String? ?? '',
      message: json['message'] as String?,
    );
  }
}
