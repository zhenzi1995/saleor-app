class OrderInquiryDraft {
  const OrderInquiryDraft({
    required this.orderId,
    required this.orderNumber,
    required this.conversationId,
    required this.draftText,
  });

  final String orderId;
  final String orderNumber;
  final int conversationId;
  final String draftText;
}

class OrderInquiryPrepareResult {
  const OrderInquiryPrepareResult({
    required this.orderId,
    required this.orderNumber,
    required this.conversationId,
    required this.draftText,
  });

  final String orderId;
  final String orderNumber;
  final int conversationId;
  final String draftText;

  factory OrderInquiryPrepareResult.fromJson(Map<String, dynamic> json) {
    return OrderInquiryPrepareResult(
      orderId: json['orderId'] as String? ?? '',
      orderNumber: json['orderNumber'] as String? ?? '',
      conversationId: (json['conversationId'] as num?)?.toInt() ?? 0,
      draftText: json['draftText'] as String? ?? '',
    );
  }
}
