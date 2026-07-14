import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../l10n/app_strings.dart';
import '../models/order.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../utils/app_messenger.dart';
import '../widgets/common_widgets.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  final String orderId;
  final Order? initialOrder;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  Order? _order;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _order = widget.initialOrder;
    _loading = _order == null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = _order == null;
      _error = null;
    });

    try {
      await ref.read(bootstrapProvider.future);
      final order = await ref.read(repositoryProvider).fetchOrder(widget.orderId);
      if (!mounted) return;
      if (order == null) {
        setState(() {
          _loading = false;
          _error = ref.read(stringsProvider).orderNotFound;
        });
        return;
      }
      setState(() {
        _order = order;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_order == null) {
          _error = e.toString();
        }
      });
    }
  }

  String _formatDate(String iso) {
    try {
      return DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(iso));
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final order = _order;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.orderDetail),
        actions: [
          if (order != null)
            IconButton(
              tooltip: strings.consultOrder,
              icon: const Icon(Icons.support_agent),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: '#${order.number}'));
                ref.read(homeTabRequestProvider.notifier).state = 2;
                Navigator.of(context).pop();
                context.showAppMessage(
                  '${strings.orderNumberCopied}: #${order.number}',
                );
              },
            ),
        ],
      ),
      body: _buildBody(strings, order),
    );
  }

  Widget _buildBody(AppStrings strings, Order? order) {
    if (_loading && order == null) {
      return LoadingView(message: strings.loadingOrder);
    }

    if (order == null) {
      return ErrorView(
        message: _error ?? strings.orderNotFound,
        onRetry: _load,
      );
    }

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null) ...[
              Card(
                color: const Color(0xFF2A1A22),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _error!,
                    style: TextStyle(color: Colors.red.shade300),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '#${order.number}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(width: 8),
                        StatusChip(label: order.status),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(strings.customerLabel(order.userEmail ?? '—')),
                    Text(strings.createdLabel(_formatDate(order.created))),
                    Text(strings.paymentLabel(
                      '${order.isPaid ? strings.paid : strings.unpaid} (${order.paymentStatus ?? ''})',
                    )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(strings.orderItems, style: Theme.of(context).textTheme.titleMedium),
            ...order.lines.map(
              (line) => Card(
                child: ListTile(
                  leading: line.thumbnailUrl != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: line.thumbnailUrl!,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                          ),
                        )
                      : const Icon(Icons.shopping_bag_outlined),
                  title: Text(line.productName),
                  subtitle: Text('${line.variantName ?? ''} × ${line.quantity}'),
                  trailing: Text(line.unitPrice?.formatted ?? ''),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _row(strings.subtotal, order.subtotal?.formatted ?? '—'),
                    _row(strings.shippingFee, order.shippingPrice?.formatted ?? '—'),
                    const Divider(),
                    _row(strings.total, order.total?.formatted ?? '—', bold: true),
                  ],
                ),
              ),
            ),
            if (order.shippingAddress != null) ...[
              const SizedBox(height: 12),
              Text(strings.shippingInfo, style: Theme.of(context).textTheme.titleMedium),
              Card(
                child: ListTile(
                  title: Text(order.shippingAddress!.fullName),
                  subtitle: Text([
                    order.shippingAddress!.streetAddress1,
                    order.shippingAddress!.streetAddress2,
                    order.shippingAddress!.city,
                    order.shippingAddress!.postalCode,
                    order.shippingAddress!.country,
                    order.shippingAddress!.phone,
                  ].whereType<String>().join('\n')),
                ),
              ),
            ],
            if (order.events.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(strings.orderEvents, style: Theme.of(context).textTheme.titleMedium),
              ...order.events.map(
                (e) => Card(
                  child: ListTile(
                    title: Text(e.type),
                    subtitle: Text(
                      '${_formatDate(e.date)}${e.message != null ? '\n${e.message}' : ''}',
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        if (_loading)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 2),
          ),
      ],
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.bold : null)),
        ],
      ),
    );
  }
}
