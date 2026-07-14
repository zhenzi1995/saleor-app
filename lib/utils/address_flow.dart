import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/address.dart';
import '../providers/providers.dart';
import '../screens/address_editor_screen.dart';

/// 打开新增/编辑地址页，保存成功后刷新账号地址并返回最新地址（如有）。
Future<UserAddress?> openAddressEditor(
  BuildContext context,
  WidgetRef ref, {
  UserAddress? address,
}) async {
  try {
    await ref.read(bootstrapProvider.future);
  } catch (_) {}

  if (!context.mounted) return null;

  final saved = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => AddressEditorScreen(address: address),
    ),
  );

  if (saved != true) return null;

  ref.invalidate(meProvider);
  final user = await ref.read(meProvider.future);
  final addresses = user?.addresses ?? [];
  if (addresses.isEmpty) return null;

  if (address != null) {
    for (final item in addresses) {
      if (item.id == address.id) return item;
    }
  }

  return addresses.firstWhere(
    (a) => a.isDefaultShipping,
    orElse: () => addresses.last,
  );
}
