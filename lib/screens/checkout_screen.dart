import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../models/address.dart';
import '../models/checkout.dart';
import '../providers/cart_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../utils/address_flow.dart';
import '../utils/app_messenger.dart';
import '../utils/auth_redirect.dart';
import '../widgets/common_widgets.dart';
import 'address_screen.dart';
import '../utils/open_login.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  UserAddress? _selectedAddress;
  String? _selectedShippingId;
  String? _selectedPaymentId;
  bool _busy = false;
  bool _applyingAddress = false;
  String? _error;
  bool _bootstrapped = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    if (_bootstrapped) return;
    _bootstrapped = true;

    try {
      await ref.read(bootstrapProvider.future);
    } catch (_) {}

    final auth = ref.read(authServiceProvider);
    if (!auth.isAuthenticated) return;

    try {
      final user = await ref.read(meProvider.future);
      final addresses = user?.addresses ?? [];
      if (addresses.isEmpty || !mounted) return;

      final preferred = addresses.firstWhere(
        (a) => a.isDefaultShipping,
        orElse: () => addresses.first,
      );
      await _applyAddress(preferred, silent: true);
    } catch (_) {}
  }

  Future<void> _applyAddress(UserAddress address, {bool silent = false}) async {
    if (_applyingAddress) return;
    setState(() {
      _applyingAddress = true;
      if (!silent) _error = null;
      _selectedAddress = address;
    });

    try {
      final user = await ref.read(meProvider.future);
      final email = user?.email ?? ref.read(authServiceProvider).email ?? '';
      if (email.isEmpty) throw Exception('Email required');

      var checkout = await ref.read(cartProvider.notifier).prepareAddress(
            email: email,
            address: address.toInput(),
          );

      final methods = checkout.shippingMethods;
      if (methods.isNotEmpty) {
        final preferredId = checkout.selectedShippingMethodId ??
            _selectedShippingId ??
            methods.first.id;
        final methodId = methods.any((m) => m.id == preferredId)
            ? preferredId
            : methods.first.id;
        if (checkout.selectedShippingMethodId != methodId) {
          checkout =
              await ref.read(cartProvider.notifier).selectShipping(methodId);
        }
        _selectedShippingId = methodId;
      }

      final gateways = checkout.paymentGateways;
      if (gateways.isNotEmpty) {
        _selectedPaymentId ??= gateways.first.id;
        if (!gateways.any((g) => g.id == _selectedPaymentId)) {
          _selectedPaymentId = gateways.first.id;
        }
      }
    } catch (e) {
      if (!mounted) return;
      if (await redirectToLoginOnSessionExpired(context, ref, error: e)) {
        return;
      }
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _applyingAddress = false);
    }
  }

  Future<void> _openAddressList() async {
    final picked = await Navigator.of(context).push<UserAddress>(
      MaterialPageRoute(
        builder: (_) => AddressScreen(
          selectionMode: true,
          selectedAddressId: _selectedAddress?.id,
        ),
      ),
    );
    if (picked != null) await _applyAddress(picked);
  }

  Future<void> _addAddress() async {
    final saved = await openAddressEditor(context, ref);
    if (saved == null || !mounted) return;
    await _applyAddress(saved);
  }

  Future<void> _selectShipping(String methodId) async {
    if (_selectedShippingId == methodId || _busy) return;
    setState(() {
      _selectedShippingId = methodId;
      _error = null;
    });
    try {
      await ref.read(cartProvider.notifier).selectShipping(methodId);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _submit() async {
    final strings = ref.read(stringsProvider);
    if (_selectedAddress == null) {
      context.showAppMessage(strings.noAddressForCheckout);
      return;
    }
    if (_selectedPaymentId == null) {
      context.showAppMessage(strings.noPaymentMethods);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final checkout = ref.read(cartProvider).checkout;
      if (checkout == null) throw Exception('Cart empty');

      if (checkout.isShippingRequired && checkout.shippingMethods.isNotEmpty) {
        final methodId = _selectedShippingId ?? checkout.shippingMethods.first.id;
        if (checkout.selectedShippingMethodId != methodId) {
          await ref.read(cartProvider.notifier).selectShipping(methodId);
        }
      }

      final result =
          await ref.read(cartProvider.notifier).pay(gatewayId: _selectedPaymentId);

      if (!mounted) return;

      final message = result.orderNumber != null
          ? strings.orderCreated('${result.orderNumber}')
          : result.eventType != null
              ? strings.paymentStatusMessage(result.eventType!)
              : strings.paymentSubmitted;

      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(strings.paymentResult),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
                if (result.orderNumber != null) Navigator.pop(context);
              },
              child: Text(strings.confirm),
            ),
          ],
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authRevisionProvider);
    final bootstrap = ref.watch(bootstrapProvider);
    final strings = ref.watch(stringsProvider);
    final cart = ref.watch(cartProvider);
    final checkout = cart.checkout;
    final auth = ref.watch(authServiceProvider);
    final me = ref.watch(meProvider);

    if (checkout == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.checkoutTitle)),
        body: EmptyView(message: strings.cartCleared),
      );
    }

    final addresses = me.maybeWhen(
      data: (user) => user?.addresses ?? const <UserAddress>[],
      orElse: () => const <UserAddress>[],
    );

    ref.listen(meProvider, (previous, next) {
      next.whenData((user) {
        if (_selectedAddress != null || _applyingAddress) return;
        final list = user?.addresses ?? [];
        if (list.isEmpty) return;
        final preferred = list.firstWhere(
          (a) => a.isDefaultShipping,
          orElse: () => list.first,
        );
        _applyAddress(preferred, silent: true);
      });
    });

    return Scaffold(
      appBar: AppBar(title: Text(strings.checkoutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.selectAddress,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (addresses.isEmpty)
                IconButton(
                  tooltip: strings.addAddress,
                  onPressed: _applyingAddress ? null : _addAddress,
                  icon: const Icon(Icons.add_location_alt_outlined),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (bootstrap.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (!auth.isAuthenticated)
            _LoginPrompt(strings: strings)
          else if (me.isLoading && addresses.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (addresses.isEmpty)
            _NoAddressCard(strings: strings, onAdd: _addAddress)
          else
            _SelectedAddressCard(
              strings: strings,
              address: _selectedAddress,
              applying: _applyingAddress,
              onOpenList: _openAddressList,
            ),
          const SizedBox(height: 20),
          Text(strings.checkoutItems, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...checkout.lines.map((line) => _CheckoutLineTile(line: line, strings: strings)),
          const SizedBox(height: 16),
          _SummaryCard(checkout: checkout, strings: strings),
          const SizedBox(height: 20),
          Text(strings.shippingMethod, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_applyingAddress)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 12),
                  Text(strings.loadingShipping),
                ],
              ),
            )
          else if (_selectedAddress == null)
            Text(
              strings.noAddressForCheckout,
              style: TextStyle(color: Colors.grey.shade600),
            )
          else if (checkout.shippingMethods.isEmpty)
            Text(
              strings.noShippingMethods,
              style: TextStyle(color: Colors.grey.shade600),
            )
          else
            ...checkout.shippingMethods.map(
              (m) => _ShippingTile(
                method: m,
                selected: (_selectedShippingId ?? checkout.selectedShippingMethodId) == m.id,
                enabled: !_busy && !_applyingAddress,
                onTap: () => _selectShipping(m.id),
              ),
            ),
          const SizedBox(height: 20),
          Text(strings.paymentMethod, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (checkout.paymentGateways.isEmpty)
            Text(
              strings.noPaymentMethods,
              style: TextStyle(color: Colors.grey.shade600),
            )
          else
            ...checkout.paymentGateways.map(
              (g) => RadioListTile<String>(
                title: Text(g.name.isNotEmpty ? g.name : g.id),
                value: g.id,
                groupValue: _selectedPaymentId ?? checkout.paymentGateways.first.id,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _selectedPaymentId = v),
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Colors.red.shade700)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: (_busy || _applyingAddress) ? null : _submit,
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(strings.startPayment),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _CheckoutLineTile extends StatelessWidget {
  const _CheckoutLineTile({required this.line, required this.strings});

  final CheckoutLine line;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 72,
                height: 72,
                child: line.thumbnailUrl != null
                    ? CachedNetworkImage(
                        imageUrl: line.thumbnailUrl!,
                        fit: BoxFit.cover,
                        memCacheWidth: 144,
                      )
                    : const ColoredBox(
                        color: Color(0xFF101019),
                        child: Icon(Icons.image_outlined, color: Color(0xFF6B7085)),
                      ),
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
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  if (line.variantName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      line.variantName,
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        line.unitPrice?.formatted ?? '',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        strings.quantityLabel(line.quantity),
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Text(
              line.totalPrice?.formatted ?? line.unitPrice?.formatted ?? '',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.checkout, required this.strings});

  final Checkout checkout;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _row(strings.subtotal, checkout.subtotal?.formatted ?? '—'),
            _row(strings.shippingFee, checkout.shippingPrice?.formatted ?? '—'),
            const Divider(),
            _row(strings.total, checkout.total?.formatted ?? '—', bold: true),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.bold : null, fontSize: bold ? 18 : null)),
        ],
      ),
    );
  }
}

class _LoginPrompt extends ConsumerWidget {
  const _LoginPrompt({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(strings.checkoutLoginHint, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => openLoginScreen(context, ref),
              child: Text(strings.goLogin),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoAddressCard extends StatelessWidget {
  const _NoAddressCard({required this.strings, required this.onAdd});

  final AppStrings strings;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(Icons.location_off_outlined, size: 40, color: Colors.grey.shade600),
            const SizedBox(height: 8),
            Text(strings.noAddressForCheckout, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: Text(strings.addAddress),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedAddressCard extends StatelessWidget {
  const _SelectedAddressCard({
    required this.strings,
    required this.address,
    required this.applying,
    required this.onOpenList,
  });

  final AppStrings strings;
  final UserAddress? address;
  final bool applying;
  final VoidCallback onOpenList;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: applying ? null : onOpenList,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: address == null
                  ? Row(
                      children: [
                        Expanded(child: Text(strings.noAddressForCheckout)),
                        Icon(
                          Icons.chevron_right,
                          color: applying
                              ? Colors.grey.shade700
                              : Theme.of(context).colorScheme.primary,
                        ),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                address!.fullName.isEmpty
                                    ? strings.recipient
                                    : address!.fullName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                address!.summary,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.chevron_right,
                            color: applying
                                ? Colors.grey.shade700
                                : Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          if (applying) const LinearProgressIndicator(minHeight: 2),
        ],
      ),
    );
  }
}

class _ShippingTile extends StatelessWidget {
  const _ShippingTile({
    required this.method,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final ShippingMethodOption method;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        leading: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: selected ? Theme.of(context).colorScheme.primary : null,
        ),
        title: Text(method.name),
        trailing: Text(
          method.price.formatted,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        onTap: enabled ? onTap : null,
      ),
    );
  }
}
