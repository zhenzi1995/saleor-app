class UserAddress {
  const UserAddress({
    required this.id,
    this.firstName,
    this.lastName,
    this.companyName,
    this.streetAddress1,
    this.streetAddress2,
    this.city,
    this.postalCode,
    this.phone,
    this.countryArea,
    this.countryCode,
    this.countryName,
    this.isDefaultShipping = false,
    this.isDefaultBilling = false,
  });

  final String id;
  final String? firstName;
  final String? lastName;
  final String? companyName;
  final String? streetAddress1;
  final String? streetAddress2;
  final String? city;
  final String? postalCode;
  final String? phone;
  final String? countryArea;
  final String? countryCode;
  final String? countryName;
  final bool isDefaultShipping;
  final bool isDefaultBilling;

  factory UserAddress.fromJson(Map<String, dynamic> json) {
    final country = json['country'] as Map<String, dynamic>?;
    return UserAddress(
      id: json['id'] as String,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      companyName: json['companyName'] as String?,
      streetAddress1: json['streetAddress1'] as String?,
      streetAddress2: json['streetAddress2'] as String?,
      city: json['city'] as String?,
      postalCode: json['postalCode'] as String?,
      phone: json['phone'] as String?,
      countryArea: json['countryArea'] as String?,
      countryCode: country?['code'] as String?,
      countryName: country?['country'] as String?,
      isDefaultShipping: json['isDefaultShippingAddress'] as bool? ?? false,
      isDefaultBilling: json['isDefaultBillingAddress'] as bool? ?? false,
    );
  }

  String get fullName =>
      [firstName, lastName].whereType<String>().join(' ').trim();

  String get summary {
    final parts = [
      fullName,
      streetAddress1,
      streetAddress2,
      city,
      countryArea,
      postalCode,
      countryName ?? countryCode,
      phone,
    ].whereType<String>().where((part) => part.trim().isNotEmpty);
    return parts.join(' · ');
  }

  Map<String, dynamic> toInput() => {
        if (firstName != null && firstName!.isNotEmpty) 'firstName': firstName,
        if (lastName != null && lastName!.isNotEmpty) 'lastName': lastName,
        if (streetAddress1 != null && streetAddress1!.isNotEmpty)
          'streetAddress1': streetAddress1,
        if (streetAddress2 != null && streetAddress2!.isNotEmpty)
          'streetAddress2': streetAddress2,
        if (city != null && city!.isNotEmpty) 'city': city,
        if (postalCode != null && postalCode!.isNotEmpty)
          'postalCode': postalCode,
        if (phone != null && phone!.isNotEmpty) 'phone': phone,
        if (countryArea != null && countryArea!.isNotEmpty)
          'countryArea': countryArea,
        'country': countryCode ?? 'CN',
      };
}
