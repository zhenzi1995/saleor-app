import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../utils/app_messenger.dart';
import '../widgets/common_widgets.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({
    super.key,
    this.categoryId,
    this.categoryName,
    this.active = true,
  });

  final String? categoryId;
  final String? categoryName;

  /// 底部 Tab 是否当前可见（切换回来时按市场刷新）
  final bool active;

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen>
    with AutomaticKeepAliveClientMixin {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _products = <Product>[];
  String? _cursor;
  bool _hasNext = true;
  bool _loading = false;
  bool _initialLoading = true;
  String? _error;
  String _search = '';
  bool _pendingReload = false;
  int? _loadedRevision;
  String? _loadedChannel;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void didUpdateWidget(ProductsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _refreshIfStale();
    }
  }

  void _refreshIfStale() {
    final revision = ref.read(channelRevisionProvider);
    final channel = ref.read(channelProvider);
    if (_loadedRevision == revision &&
        _loadedChannel == channel &&
        _products.isNotEmpty &&
        _error == null) {
      return;
    }
    _load(reset: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_loading &&
        _hasNext) {
      _load();
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) {
      if (reset) _pendingReload = true;
      return;
    }
    setState(() {
      _loading = true;
      if (reset) {
        _initialLoading = _products.isEmpty;
        _error = null;
        _cursor = null;
        _hasNext = true;
      }
    });

    try {
      await ref.read(bootstrapProvider.future);
      final repo = ref.read(repositoryProvider);
      final result = await repo.fetchProducts(
        after: reset ? null : _cursor,
        search: _search.isEmpty ? null : _search,
        categoryId: widget.categoryId,
      );
      if (!mounted) return;
      setState(() {
        if (reset) _products.clear();
        _products.addAll(result.items);
        _cursor = result.endCursor;
        _hasNext = result.hasNextPage;
        _error = null;
        _loadedRevision = ref.read(channelRevisionProvider);
        _loadedChannel = ref.read(channelProvider);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _initialLoading = false;
        });
        if (_pendingReload) {
          _pendingReload = false;
          _load(reset: true);
        }
      }
    }
  }

  void _onSearch(String value) {
    _search = value.trim();
    _load(reset: true);
  }

  Future<void> _addProductToCart(Product product) async {
    final strings = ref.read(stringsProvider);
    final variant = await _selectVariant(product);
    if (variant == null) return;

    try {
      await ref.read(cartProvider.notifier).addToCart(variant.id);
      if (!mounted) return;
      context.showAppMessage(
        strings.addedToCartDetail(product.name, variant.name),
      );
    } catch (e) {
      if (!mounted) return;
      context.showAppMessage(strings.addToCartFailedDetail('$e'));
    }
  }

  Future<ProductVariant?> _selectVariant(Product product) async {
    final strings = ref.read(stringsProvider);
    final variants = product.purchasableVariants;
    if (variants.isEmpty) {
      context.showAppMessage(strings.noPurchasableVariant);
      return null;
    }
    if (variants.length == 1) return variants.first;

    return showModalBottomSheet<ProductVariant>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        var selected = variants.first;
        return SafeArea(
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.78,
                ),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.selectVariant,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Flexible(
                      child: GridView.builder(
                        shrinkWrap: true,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: 3.4,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                            ),
                        itemCount: variants.length,
                        itemBuilder: (context, index) {
                          final variant = variants[index];
                          final isSelected = selected.id == variant.id;
                          return OutlinedButton.icon(
                            onPressed: () =>
                                setSheetState(() => selected = variant),
                            icon: isSelected
                                ? const Icon(Icons.check_rounded, size: 18)
                                : const SizedBox(width: 18),
                            label: Text(
                              '${variant.name} · ${variant.price?.formatted ?? product.priceLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              side: BorderSide(
                                color: isSelected
                                    ? const Color(0xFF66F7FF)
                                    : const Color(0xFF3E3E72),
                                width: isSelected ? 1.6 : 1,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).pop(selected),
                        icon: const Icon(Icons.local_mall_outlined),
                        label: Text(strings.addToCart),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildProductBody(AppStrings strings) {
    if (_initialLoading) {
      return LoadingView(message: strings.loadingProducts);
    }
    if (_error != null && _products.isEmpty) {
      return ErrorView(message: _error!, onRetry: () => _load(reset: true));
    }
    if (_products.isEmpty) {
      return EmptyView(
        message: strings.noProducts,
        icon: Icons.inventory_2_outlined,
      );
    }
    return GridView.builder(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.62,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: _products.length + (_hasNext ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= _products.length) {
          return const Center(child: CircularProgressIndicator());
        }
        final product = _products[index];
        return ProductCard(
          product: product,
          onAddToCart: product.canPurchase
              ? () => _addProductToCart(product)
              : null,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProductDetailScreen(slug: product.slug),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final strings = ref.watch(stringsProvider);
    ref.listen<String>(channelProvider, (previous, next) {
      if (previous == null || previous == next) return;
      _search = '';
      _searchController.clear();
      _load(reset: true);
    });
    ref.listen<int>(channelRevisionProvider, (previous, next) {
      if (previous == null || previous == next) return;
      if (widget.active) _load(reset: true);
    });
    ref.listen(localeProvider, (previous, next) {
      if (previous == null || previous == next) return;
      _load(reset: true);
    });

    return NeonPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: SearchBar(
              controller: _searchController,
              hintText: strings.searchProductsHint,
              leading: const Icon(
                Icons.search,
                color: Color(0xFF00F5FF),
                size: 22,
              ),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 14),
              ),
              constraints: const BoxConstraints(minHeight: 44, maxHeight: 44),
              backgroundColor: const WidgetStatePropertyAll(Color(0xFF151520)),
              surfaceTintColor: const WidgetStatePropertyAll(
                Colors.transparent,
              ),
              elevation: const WidgetStatePropertyAll(0),
              side: const WidgetStatePropertyAll(
                BorderSide(color: Color(0xFF24243A)),
              ),
              hintStyle: const WidgetStatePropertyAll(
                TextStyle(
                  color: Color(0xFFB7B7C9),
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              textStyle: const WidgetStatePropertyAll(
                TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              onSubmitted: _onSearch,
              trailing: [
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear, color: Colors.white70),
                    onPressed: () {
                      _searchController.clear();
                      _onSearch('');
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load(reset: true),
              child: _products.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.sizeOf(context).height * 0.55,
                          child: _buildProductBody(strings),
                        ),
                      ],
                    )
                  : _buildProductBody(strings),
            ),
          ),
        ],
      ),
    );
  }
}
