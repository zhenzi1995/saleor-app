class Market {
  const Market({
    required this.channel,
    required this.label,
    required this.countryCode,
    required this.currencyCode,
  });

  final String channel;
  final String label;
  final String countryCode;
  final String currencyCode;

  String get subtitle => '$countryCode · $currencyCode';

  factory Market.fromChannelJson(Map<String, dynamic> json) {
    final slug = json['slug'] as String? ?? '';
    final name = json['name'] as String? ?? slug;
    final currency = json['currencyCode'] as String? ?? 'USD';
    final country =
        (json['defaultCountry'] as Map<String, dynamic>?)?['code'] as String? ??
        (json['countryCode'] as String?) ??
        _guessCountryCode(slug: slug, name: name, currencyCode: currency);
    return Market(
      channel: slug,
      label: name,
      countryCode: country,
      currencyCode: currency,
    );
  }

  static String _guessCountryCode({
    required String slug,
    required String name,
    required String currencyCode,
  }) {
    final hint = '${slug}_$name'.toLowerCase();
    if (hint.contains('japan') || hint.contains('-jp') || currencyCode == 'JPY') {
      return 'JP';
    }
    if (hint.contains('eu') || currencyCode == 'EUR') return 'EU';
    if (hint.contains('us') || hint.contains('america') || currencyCode == 'USD') {
      return 'US';
    }
    return '';
  }
}
