import 'dart:convert';

/// Saleor 商品/店铺描述可能是 EditorJS JSON 或纯文本
String parseRichText(String? raw) {
  if (raw == null || raw.isEmpty) return '';

  final trimmed = raw.trim();
  if (!trimmed.startsWith('{')) return trimmed;

  try {
    final json = jsonDecode(trimmed) as Map<String, dynamic>;
    final blocks = json['blocks'] as List<dynamic>? ?? [];
    final parts = <String>[];

    for (final block in blocks) {
      if (block is! Map<String, dynamic>) continue;
      final data = block['data'] as Map<String, dynamic>?;
      if (data == null) continue;

      final text = data['text'] as String?;
      if (text != null && text.isNotEmpty) {
        parts.add(text);
        continue;
      }

      final items = data['items'] as List<dynamic>?;
      if (items != null) {
        parts.addAll(items.whereType<String>());
      }
    }

    return parts.join('\n\n');
  } catch (_) {
    return trimmed;
  }
}
