/// 提交前整理地址字段，避免详细地址重复省/市/县导致 Saleor 校验失败。
String normalizeStreetAddress(
  String street, {
  required String city,
  required String countryArea,
}) {
  if (street.isEmpty) return street;

  var result = street.trim();
  final prefixes = <String>{
    if (countryArea.isNotEmpty) countryArea,
    if (city.isNotEmpty) city,
  }.toList()
    ..sort((a, b) => b.length.compareTo(a.length));

  var changed = true;
  while (changed) {
    changed = false;
    for (final prefix in prefixes) {
      if (result.startsWith(prefix)) {
        result = result.substring(prefix.length).trim();
        changed = true;
      }
    }
    final municipal = RegExp(r'^[\u4e00-\u9fa5]{2,}?市');
    final municipalMatch = municipal.matchAsPrefix(result);
    if (municipalMatch != null) {
      result = result.substring(municipalMatch.end).trim();
      changed = true;
      continue;
    }
    final county = RegExp(r'^[\u4e00-\u9fa5]{2,}?[县區]');
    final countyMatch = county.matchAsPrefix(result);
    if (countyMatch != null) {
      result = result.substring(countyMatch.end).trim();
      changed = true;
    }
  }

  return result.isEmpty ? street.trim() : result;
}
