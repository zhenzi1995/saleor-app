import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../models/address.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../utils/address_flow.dart';
import '../utils/app_messenger.dart';
import '../utils/auth_redirect.dart';
import '../widgets/common_widgets.dart';
import '../utils/open_login.dart';

export 'address_editor_screen.dart';

class AddressScreen extends ConsumerStatefulWidget {
  const AddressScreen({
    super.key,
    this.selectionMode = false,
    this.selectedAddressId,
  });

  /// 从结算页进入：点击地址即选中并返回
  final bool selectionMode;
  final String? selectedAddressId;

  @override
  ConsumerState<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends ConsumerState<AddressScreen> {
  bool _openingEditor = false;

  Future<void> _openEditor({UserAddress? address}) async {
    if (_openingEditor) return;
    setState(() => _openingEditor = true);
    try {
      await openAddressEditor(context, ref, address: address);
    } finally {
      if (mounted) setState(() => _openingEditor = false);
    }
  }

  Future<void> _deleteAddress(UserAddress address) async {
    final strings = ref.read(stringsProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deleteAddress),
        content: Text(strings.deleteAddressConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(repositoryProvider).deleteAddress(address.id);
      ref.invalidate(meProvider);
      if (mounted) {
        context.showAppSuccess(strings.addressDeleted);
      }
    } catch (e) {
      if (!mounted) return;
      if (await redirectToLoginOnSessionExpired(context, ref, error: e)) {
        return;
      }
      if (!mounted) return;
      context.showAppError(localizeGraphQLError(e.toString(), strings));
    }
  }

  Future<void> _setDefault(UserAddress address) async {
    final strings = ref.read(stringsProvider);
    try {
      await ref.read(repositoryProvider).setDefaultShippingAddress(address.id);
      ref.invalidate(meProvider);
      if (mounted) {
        context.showAppSuccess(strings.defaultAddressSet);
      }
    } catch (e) {
      if (!mounted) return;
      if (await redirectToLoginOnSessionExpired(context, ref, error: e)) {
        return;
      }
      if (!mounted) return;
      context.showAppError(localizeGraphQLError(e.toString(), strings));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bootstrap = ref.watch(bootstrapProvider);
    ref.watch(authRevisionProvider);
    final strings = ref.watch(stringsProvider);
    final auth = ref.watch(authServiceProvider);
    final me = ref.watch(meProvider);

    if (bootstrap.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.addressTitle)),
        body: LoadingView(message: strings.loadingAddresses),
      );
    }

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.addressTitle)),
        body: NeonPage(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 48),
                const SizedBox(height: 12),
                Text(strings.addressLoginHint),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final ok = await openLoginScreen(context, ref);
                    if (ok == true) {
                      ref.invalidate(meProvider);
                      ref.read(authRevisionProvider.notifier).state++;
                    }
                  },
                  child: Text(strings.goLogin),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.selectionMode ? strings.selectAddress : strings.addressTitle,
        ),
        actions: [
          if (!widget.selectionMode)
            IconButton(
              tooltip: strings.addAddress,
              onPressed: _openingEditor ? null : () => _openEditor(),
              icon: const Icon(Icons.add),
            ),
        ],
      ),
      body: NeonPage(
        child: me.when(
          loading: () => LoadingView(message: strings.loadingAddresses),
          error: (error, _) => ErrorView(
            message: error.toString(),
            onRetry: () => ref.invalidate(meProvider),
          ),
          data: (user) {
            final addresses = user?.addresses ?? [];
            if (addresses.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.55,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 48,
                          color: Colors.white38,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          strings.noAddresses,
                          style: const TextStyle(color: Colors.white60),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _openingEditor ? null : () => _openEditor(),
                          icon: _openingEditor
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.add),
                          label: Text(strings.addAddress),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(meProvider);
                await ref.read(meProvider.future);
              },
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                itemCount: addresses.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final address = addresses[index];
                  final selected =
                      widget.selectionMode &&
                      address.id == widget.selectedAddressId;
                  return _AddressCard(
                    strings: strings,
                    address: address,
                    selectionMode: widget.selectionMode,
                    selected: selected,
                    onTap: widget.selectionMode
                        ? () => Navigator.of(context).pop(address)
                        : null,
                    onEdit: () => _openEditor(address: address),
                    onDelete: () => _deleteAddress(address),
                    onSetDefault: widget.selectionMode ||
                            address.isDefaultShipping
                        ? null
                        : () => _setDefault(address),
                  );
                },
              ),
            );
          },
        ),
      ),
      floatingActionButton: widget.selectionMode
          ? FloatingActionButton.extended(
              onPressed: _openingEditor ? null : () => _openEditor(),
              icon: const Icon(Icons.add),
              label: Text(strings.addAddress),
            )
          : me.maybeWhen(
              data: (user) => (user?.addresses ?? []).isEmpty
                  ? null
                  : FloatingActionButton.extended(
                      onPressed: _openingEditor ? null : () => _openEditor(),
                      icon: const Icon(Icons.add),
                      label: Text(strings.addAddress),
                    ),
              orElse: () => null,
            ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.strings,
    required this.address,
    this.selectionMode = false,
    this.selected = false,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onSetDefault,
  });

  final AppStrings strings;
  final UserAddress address;
  final bool selectionMode;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onSetDefault;

  @override
  Widget build(BuildContext context) {
    final addressBody = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (selectionMode) ...[
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                color: selected
                    ? const Color(0xFF66F7FF)
                    : const Color(0xFF6B7085),
                size: 22,
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                address.fullName.isEmpty ? strings.recipient : address.fullName,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ),
            if (!selectionMode && address.isDefaultShipping)
              _StatusPill(label: strings.defaultAddress),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          address.summary,
          style: const TextStyle(
            color: Color(0xFFB8BED2),
            height: 1.45,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );

    return NeonPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onTap == null)
            addressBody
          else
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: addressBody,
              ),
            ),
          if (onEdit != null || onDelete != null || onSetDefault != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                if (onEdit != null)
                  TextButton(onPressed: onEdit, child: Text(strings.edit)),
                if (onSetDefault != null)
                  TextButton(
                    onPressed: onSetDefault,
                    child: Text(strings.setDefaultAddress),
                  ),
                if (onDelete != null)
                  TextButton(onPressed: onDelete, child: Text(strings.delete)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF66F7FF).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFF66F7FF).withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF66F7FF),
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
