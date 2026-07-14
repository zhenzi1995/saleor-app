class DialCode {
  const DialCode({
    required this.countryCode,
    required this.dial,
    required this.labelZh,
    required this.labelEn,
    required this.labelJa,
  });

  final String countryCode;
  final String dial;
  final String labelZh;
  final String labelEn;
  final String labelJa;

  String labelFor(String languageCode) => switch (languageCode) {
        'en' => labelEn,
        'ja' => labelJa,
        _ => labelZh,
      };

  static const defaults = <DialCode>[
    DialCode(
      countryCode: 'CN',
      dial: '+86',
      labelZh: '中国 +86',
      labelEn: 'China +86',
      labelJa: '中国 +86',
    ),
    DialCode(
      countryCode: 'US',
      dial: '+1',
      labelZh: '美国 +1',
      labelEn: 'US +1',
      labelJa: '米国 +1',
    ),
    DialCode(
      countryCode: 'JP',
      dial: '+81',
      labelZh: '日本 +81',
      labelEn: 'Japan +81',
      labelJa: '日本 +81',
    ),
    DialCode(
      countryCode: 'DE',
      dial: '+49',
      labelZh: '德国 +49',
      labelEn: 'Germany +49',
      labelJa: 'ドイツ +49',
    ),
    DialCode(
      countryCode: 'GB',
      dial: '+44',
      labelZh: '英国 +44',
      labelEn: 'UK +44',
      labelJa: '英国 +44',
    ),
    DialCode(
      countryCode: 'HK',
      dial: '+852',
      labelZh: '香港 +852',
      labelEn: 'Hong Kong +852',
      labelJa: '香港 +852',
    ),
    DialCode(
      countryCode: 'TW',
      dial: '+886',
      labelZh: '台湾 +886',
      labelEn: 'Taiwan +886',
      labelJa: '台湾 +886',
    ),
  ];

  static DialCode forCountry(String countryCode) {
    return defaults.firstWhere(
      (item) => item.countryCode == countryCode,
      orElse: () => defaults.first,
    );
  }

  static DialCode? parsePhone(String? phone) {
    if (phone == null || phone.isEmpty) return null;
    final normalized = phone.replaceAll(RegExp(r'[\s-]'), '');
    final sorted = [...defaults]..sort((a, b) => b.dial.length.compareTo(a.dial.length));
    for (final item in sorted) {
      if (normalized.startsWith(item.dial)) return item;
    }
    return null;
  }

  static String localNumber(String? phone, DialCode dial) {
    if (phone == null || phone.isEmpty) return '';
    final normalized = phone.replaceAll(RegExp(r'[\s-]'), '');
    if (normalized.startsWith(dial.dial)) {
      return normalized.substring(dial.dial.length);
    }
    if (normalized.startsWith('+')) return normalized;
    return normalized;
  }

  String formatPhone(String local) {
    final digits = local.replaceAll(RegExp(r'[\s-]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('+')) return digits;
    return '$dial$digits';
  }
}
