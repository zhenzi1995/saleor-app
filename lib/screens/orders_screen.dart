import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/order.dart';
import '../models/order_inquiry_draft.dart';
import '../models/product.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../services/order_inquiry_service.dart';
import '../utils/app_messenger.dart';
import '../utils/auth_redirect.dart';
import '../widgets/common_widgets.dart';
import '../utils/open_login.dart';
import 'order_detail_screen.dart';
import 'write_review_screen.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key, this.active = false});

  /// 底部 Tab 是否当前可见
  final bool active;

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen>
    with AutomaticKeepAliveClientMixin {
  final _scrollController = ScrollController();
  final _orders = <Order>[];
  String? _cursor;
  bool _hasNext = true;
  bool _loading = false;
  bool _initialLoading = true;
  String? _error;
  bool _pendingReload = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (widget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load(reset: true));
    }
  }

  @override
  void didUpdateWidget(OrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _load(reset: true);
    }
  }

  @override
  void dispose() {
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

    final auth = ref.read(authServiceProvider);
    if (!auth.isAuthenticated) {
      if (mounted) {
        setState(() {
          _initialLoading = false;
          _error = null;
        });
      }
      return;
    }

    setState(() {
      _loading = true;
      if (reset) _error = null;
    });

    try {
      final result = await ref.read(repositoryProvider).fetchOrders(
            after: reset ? null : _cursor,
          );
      if (!mounted) return;
      setState(() {
        if (reset) _orders.clear();
        final items = [...result.items]
          ..sort((a, b) => b.created.compareTo(a.created));
        _orders.addAll(items);
        _cursor = result.endCursor;
        _hasNext = result.hasNextPage;
      });
    } catch (e) {
      if (!mounted) return;
      if (await redirectToLoginOnSessionExpired(context, ref, error: e)) {
        return;
      }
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

  String _formatDate(String iso) {
    try {
      return DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(iso));
    } catch (_) {
      return iso;
    }
  }

  Future<void> _writeReviewForOrder(Order order) async {
    final strings = ref.read(stringsProvider);
    final lines = order.lines
        .where((l) => l.productId != null && (l.productSlug?.isNotEmpty ?? false))
        .toList();
    if (lines.isEmpty) {
      context.showAppWarning(strings.reviewProductUnavailable);
      return;
    }

    OrderLine line = lines.first;
    if (lines.length > 1) {
      final picked = await showModalBottomSheet<OrderLine>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Text(
                  strings.writeReview,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
              ),
              ...lines.map(
                (item) => ListTile(
                  title: Text(item.productName),
                  subtitle: Text(item.variantName ?? ''),
                  onTap: () => Navigator.pop(ctx, item),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      );
      if (picked == null || !mounted) return;
      line = picked;
    }

    if (!mounted) return;
    final product = Product(
      id: line.productId!,
      name: line.productName,
      slug: line.productSlug!,
    );

    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WriteReviewScreen(product: product),
      ),
    );
  }

  Future<void> _startOrderInquiry(Order order) async {
    final strings = ref.read(stringsProvider);
    final auth = ref.read(authServiceProvider);
    final email = auth.email;
    if (email == null || email.isEmpty) {
      if (!mounted) return;
      context.showAppMessage(strings.loginToConsultOrder);
      return;
    }

    try {
      final me = await ref.read(meProvider.future);
      final name = me?.displayName;
      final bridge = ref.read(bridgeBaseUrlProvider);
      final result = await OrderInquiryService(bridgeBaseUrl: bridge).prepare(
        orderId: order.id,
        email: email,
        name: name,
      );

      if (!mounted) return;
      ref.read(orderInquiryDraftProvider.notifier).state = OrderInquiryDraft(
        orderId: result.orderId,
        orderNumber: result.orderNumber,
        conversationId: result.conversationId,
        draftText: result.draftText,
      );
      ref.read(homeTabRequestProvider.notifier).state = 2;
      context.showAppMessage(strings.orderSyncedToSupport('${order.number}'));
    } catch (e) {
      if (!mounted) return;
      context.showAppMessage(strings.consultFailed('$e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    ref.listen(authRevisionProvider, (previous, next) {
      if (previous != next && widget.active) {
        _load(reset: true);
      }
    });
    ref.watch(authRevisionProvider);
    final strings = ref.watch(stringsProvider);
    final auth = ref.watch(authServiceProvider);

    if (_initialLoading && _orders.isEmpty && _error == null) {
      return LoadingView(message: strings.loadingOrders);
    }

    if (!auth.isAuthenticated) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 12),
            Text(strings.ordersLoginRequired),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                final ok = await openLoginScreen(context, ref);
                if (ok == true) {
                  ref.invalidate(meProvider);
                  _load(reset: true);
                }
              },
              child: Text(strings.goLogin),
            ),
          ],
        ),
      );
    }

    if (_orders.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _load(reset: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.55,
              child: _loading
                  ? LoadingView(message: strings.loadingOrders)
                  : _error != null
                  ? ErrorView(message: _error!, onRetry: () => _load(reset: true))
                  : EmptyView(
                      message: strings.noOrders,
                      icon: Icons.receipt_long_outlined,
                    ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _orders.length + (_hasNext ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _orders.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final order = _orders[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  title: Row(
                    children: [
                      Text(
                        '#${order.number}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 8),
                      StatusChip(label: order.status),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      Text(order.userEmail ?? strings.guest),
                      Text(_formatDate(order.created)),
                      if (order.lines.isNotEmpty)
                        Text(
                          strings.orderItemSummary(
                            order.lines.length,
                            order.total?.formatted ?? '',
                          ),
                        ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => OrderDetailScreen(
                        orderId: order.id,
                        initialOrder: order,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (order.lines.any(
                        (l) =>
                            l.productId != null &&
                            (l.productSlug?.isNotEmpty ?? false),
                      ))
                        TextButton.icon(
                          onPressed: () => _writeReviewForOrder(order),
                          icon: const Icon(Icons.rate_review_outlined, size: 18),
                          label: Text(strings.writeReview),
                        ),
                      TextButton.icon(
                        onPressed: () => _startOrderInquiry(order),
                        icon: const Icon(Icons.support_agent_outlined, size: 18),
                        label: Text(strings.consultOrder),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
