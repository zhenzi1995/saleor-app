import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../models/product.dart';
import '../models/review.dart';
import '../providers/cart_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../services/review_service.dart';
import '../utils/app_messenger.dart';
import '../widgets/common_widgets.dart';
import 'cart_screen.dart';
import 'checkout_screen.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  late Future<Product?> _future;
  String? _selectedVariantId;
  bool _adding = false;
  bool _buying = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Product?> _load() async {
    await ref.read(bootstrapProvider.future);
    return ref.read(repositoryProvider).fetchProduct(widget.slug);
  }

  String? _resolveVariantId(Product product) =>
      _selectedVariantId ??
      (product.variants.isNotEmpty ? product.variants.first.id : null);

  Future<void> _addToCart(Product product) async {
    final strings = ref.read(stringsProvider);
    final variantId = _resolveVariantId(product);
    if (variantId == null) {
      context.showAppError(strings.noAvailableVariant);
      return;
    }

    setState(() => _adding = true);
    try {
      await ref.read(cartProvider.notifier).addToCart(variantId);
      if (!mounted) return;
      context.showAppSuccess(
        strings.addedToCart,
        action: SnackBarAction(
          label: strings.viewCart,
          textColor: const Color(0xFF55F0A6),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CartScreen()),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      context.showAppError(strings.addToCartFailedDetail('$e'));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _buyNow(Product product) async {
    final strings = ref.read(stringsProvider);
    final variantId = _resolveVariantId(product);
    if (variantId == null) {
      context.showAppError(strings.noAvailableVariant);
      return;
    }

    setState(() => _buying = true);
    try {
      await ref.read(cartProvider.notifier).clearCart();
      await ref.read(cartProvider.notifier).addToCart(variantId);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const CheckoutScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      context.showAppError(strings.addToCartFailedDetail('$e'));
    } finally {
      if (mounted) setState(() => _buying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final busy = _adding || _buying;
    return Scaffold(
      appBar: AppBar(title: Text(strings.productDetail)),
      bottomNavigationBar: FutureBuilder<Product?>(
        future: _future,
        builder: (context, snapshot) {
          final product = snapshot.data;
          if (product == null) return const SizedBox.shrink();
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: busy ? null : () => _addToCart(product),
                      icon: _adding
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add_shopping_cart),
                      label: Text(strings.addToCart),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: busy ? null : () => _buyNow(product),
                      icon: _buying
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.flash_on_rounded),
                      label: Text(strings.buyNow),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      body: FutureBuilder<Product?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return LoadingView(message: strings.loadingDetail);
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: snapshot.error.toString(),
              onRetry: () => setState(() => _future = _load()),
            );
          }
          final product = snapshot.data;
          if (product == null) {
            return EmptyView(message: strings.productNotFound);
          }

          if (_selectedVariantId == null && product.variants.isNotEmpty) {
            _selectedVariantId = product.variants.first.id;
          }

          final images = [
            if (product.thumbnailUrl != null) product.thumbnailUrl!,
            ...product.mediaUrls,
          ];

          return ListView(
            children: [
              if (images.isNotEmpty)
                SizedBox(
                  height: 280,
                  child: PageView.builder(
                    itemCount: images.length,
                    itemBuilder: (_, i) => CachedNetworkImage(
                      imageUrl: images[i],
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (product.categoryName != null)
                      Text(
                        product.categoryName!,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      product.name,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      product.priceLabel,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (product.description != null &&
                        product.description!.isNotEmpty)
                      Text(product.description!),
                    if (product.variants.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        strings.selectVariant,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: product.variants.map((v) {
                          final selected = _selectedVariantId == v.id;
                          return ChoiceChip(
                            label: Text(
                              '${v.name} · ${v.price?.formatted ?? ''}',
                            ),
                            selected: selected,
                            onSelected: (_) =>
                                setState(() => _selectedVariantId = v.id),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 28),
                    ProductReviewsSection(product: product),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class ProductReviewsSection extends ConsumerStatefulWidget {
  const ProductReviewsSection({super.key, required this.product});

  final Product product;

  @override
  ConsumerState<ProductReviewsSection> createState() =>
      _ProductReviewsSectionState();
}

class _ProductReviewsSectionState extends ConsumerState<ProductReviewsSection> {
  late Future<ProductReviewsResult> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant ProductReviewsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id) {
      _future = _load();
    }
  }

  Future<ProductReviewsResult> _load() {
    final service = ReviewService(
      bridgeBaseUrl: ref.read(bridgeBaseUrlProvider),
    );
    return service.fetchProductReviews(widget.product.id);
  }

  void _reload() {
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    return FutureBuilder<ProductReviewsResult>(
      future: _future,
      builder: (context, snapshot) {
        final data = snapshot.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.userReviews,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            if (snapshot.connectionState != ConnectionState.done)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (snapshot.hasError)
              _ReviewMessage(
                icon: Icons.error_outline,
                message: strings.reviewsLoadFailed,
                actionLabel: strings.retry,
                onAction: _reload,
              )
            else if (data == null || data.summary.totalCount == 0)
              _ReviewMessage(
                icon: Icons.chat_bubble_outline,
                message: strings.noReviews,
              )
            else ...[
              _ReviewSummary(summary: data.summary, strings: strings),
              const SizedBox(height: 12),
              ...data.reviews.map(
                (review) => _ReviewTile(review: review, strings: strings),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ReviewSummary extends StatelessWidget {
  const _ReviewSummary({required this.summary, required this.strings});

  final ProductReviewSummary summary;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.star_rounded, color: Colors.amber.shade700),
          const SizedBox(width: 8),
          Text(
            summary.averageRating.toStringAsFixed(1),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(width: 8),
          Text(strings.reviewCount(summary.totalCount)),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.strings});

  final ProductReview review;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final author = review.userName?.isNotEmpty == true
        ? review.userName!
        : _maskEmail(review.userEmail, strings);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Stars(rating: review.rating),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  author,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(review.content, style: const TextStyle(height: 1.45)),
          const Divider(height: 22),
        ],
      ),
    );
  }

  static String _maskEmail(String? email, AppStrings strings) {
    if (email == null || !email.contains('@')) return strings.anonymousUser;
    final parts = email.split('@');
    final name = parts.first;
    final masked = name.length <= 2
        ? '${name.isEmpty ? '*' : name[0]}*'
        : '${name.substring(0, 2)}***';
    return '$masked@${parts.last}';
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.rating});

  final int rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final value = index + 1;
        return Icon(
          value <= rating ? Icons.star_rounded : Icons.star_border_rounded,
          color: Colors.amber.shade700,
          size: 22,
        );
      }),
    );
  }
}

class _ReviewMessage extends StatelessWidget {
  const _ReviewMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, size: 30),
          const SizedBox(height: 8),
          Text(message),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 10),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
