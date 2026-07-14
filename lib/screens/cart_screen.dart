import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/cart_provider.dart';
import '../providers/locale_provider.dart';
import '../utils/app_messenger.dart';
import '../widgets/common_widgets.dart';
import 'checkout_screen.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final cart = ref.watch(cartProvider);

    if (cart.loading && cart.checkout == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.cartTitle)),
        body: NeonPage(child: LoadingView(message: strings.loadingCart)),
      );
    }

    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.cartTitle)),
        body: NeonPage(
          child: EmptyView(
            message: strings.cartEmpty,
            icon: Icons.shopping_cart_outlined,
          ),
        ),
      );
    }

    final checkout = cart.checkout!;

    return Scaffold(
      appBar: AppBar(title: Text(strings.cartTitle)),
      body: NeonPage(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: checkout.lines.length,
                itemBuilder: (context, index) {
                  final line = checkout.lines[index];
                  return NeonPanel(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 74,
                              height: 74,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF101019),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFF2D2D3D),
                                ),
                              ),
                              child: line.thumbnailUrl != null
                                  ? CachedNetworkImage(
                                      imageUrl: line.thumbnailUrl!,
                                      fit: BoxFit.contain,
                                    )
                                  : const PremiumIcon(
                                      icon: Icons.shopping_bag_outlined,
                                      size: 52,
                                      iconSize: 26,
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    line.productName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    line.variantName,
                                    style: const TextStyle(
                                      color: Color(0xFF9EA3B8),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    line.unitPrice?.formatted ?? '',
                                    style: const TextStyle(
                                      color: Color(0xFFFFE878),
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AccentIconButton(
                              icon: Icons.delete_outline,
                              tooltip: strings.remove,
                              color: const Color(0xFFFF5A7A),
                              onPressed: cart.loading
                                  ? null
                                  : () async {
                                      try {
                                        await ref
                                            .read(cartProvider.notifier)
                                            .removeLine(line.id);
                                      } catch (e) {
                                        if (!context.mounted) return;
                                        context.showAppMessage(
                                          '${strings.removeFailed}: $e',
                                        );
                                      }
                                    },
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            QuantityStepper(
                              quantity: line.quantity,
                              enabled: !cart.loading,
                              onDecrease: () => ref
                                  .read(cartProvider.notifier)
                                  .updateQuantity(line.id, line.quantity - 1),
                              onIncrease: () => ref
                                  .read(cartProvider.notifier)
                                  .updateQuantity(line.id, line.quantity + 1),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFF101018),
                  border: Border(top: BorderSide(color: Color(0xFF2D2D3D))),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          strings.total,
                          style: const TextStyle(
                            fontSize: 17,
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          checkout.total?.formatted ?? '—',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFFFE878),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: cart.loading
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const CheckoutScreen(),
                                ),
                              ),
                        icon: cart.loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.flash_on_rounded),
                        label: Text(strings.checkout),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
