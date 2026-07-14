import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:saleor_app/main.dart';

void main() {
  testWidgets('App boots and shows loading', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: SaleorApp()));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
