import 'address.dart';

class SaleorUser {
  const SaleorUser({
    required this.id,
    required this.email,
    this.firstName,
    this.lastName,
    this.isActive = true,
    this.isStaff = false,
    this.dateJoined,
    this.lastLogin,
    this.orderCount = 0,
    this.city,
    this.country,
    this.avatarUrl,
    this.permissions = const [],
    this.addresses = const [],
  });

  final String id;
  final String email;
  final String? firstName;
  final String? lastName;
  final bool isActive;
  final bool isStaff;
  final String? dateJoined;
  final String? lastLogin;
  final int orderCount;
  final String? city;
  final String? country;
  final String? avatarUrl;
  final List<String> permissions;
  final List<UserAddress> addresses;

  factory SaleorUser.fromJson(Map<String, dynamic> json) {
    return SaleorUser(
      id: json['id'] as String,
      email: json['email'] as String? ?? '',
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      isStaff: json['isStaff'] as bool? ?? false,
      dateJoined: json['dateJoined'] as String?,
      lastLogin: json['lastLogin'] as String?,
      orderCount: (json['orders'] as Map<String, dynamic>?)?['totalCount'] as int? ?? 0,
      city: (json['defaultShippingAddress'] as Map<String, dynamic>?)?['city']
          as String?,
      country: (json['defaultShippingAddress'] as Map<String, dynamic>?)?['country']
          ?['country'] as String?,
      avatarUrl: (json['avatar'] as Map<String, dynamic>?)?['url'] as String?,
      permissions: (json['userPermissions'] as List<dynamic>?)
              ?.map((p) => (p as Map<String, dynamic>)['name'] as String? ?? '')
              .where((n) => n.isNotEmpty)
              .toList() ??
          [],
      addresses: (json['addresses'] as List<dynamic>?)
              ?.map((a) => UserAddress.fromJson(a as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  SaleorUser copyWith({
    String? firstName,
    String? lastName,
    List<UserAddress>? addresses,
  }) {
    return SaleorUser(
      id: id,
      email: email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      isActive: isActive,
      isStaff: isStaff,
      dateJoined: dateJoined,
      lastLogin: lastLogin,
      orderCount: orderCount,
      city: city,
      country: country,
      avatarUrl: avatarUrl,
      permissions: permissions,
      addresses: addresses ?? this.addresses,
    );
  }

  String get displayName {
    final name = [firstName, lastName].whereType<String>().join(' ').trim();
    return name.isEmpty ? email : name;
  }
}
