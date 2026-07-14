class Money {
  const Money({required this.amount, required this.currency});

  final double amount;
  final String currency;

  factory Money.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const Money(amount: 0, currency: 'USD');
    return Money(
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? 'USD',
    );
  }

  String get formatted => '$currency ${amount.toStringAsFixed(2)}';
}
