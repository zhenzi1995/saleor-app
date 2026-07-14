import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/saleor_config.dart';
import '../models/checkout.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../services/checkout_repository.dart';

class CartState {
  const CartState({this.checkout, this.loading = false, this.error});

  final Checkout? checkout;
  final bool loading;
  final String? error;

  int get itemCount => checkout?.totalQuantity ?? 0;
  bool get isEmpty => checkout == null || checkout!.lines.isEmpty;

  CartState copyWith({
    Checkout? checkout,
    bool? loading,
    String? error,
    bool clearError = false,
  }) {
    return CartState(
      checkout: checkout ?? this.checkout,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier(this._ref) : super(const CartState()) {
    _init();
  }

  final Ref _ref;
  String get _checkoutIdKey =>
      'saleor_checkout_id_${_ref.read(channelProvider)}';

  CheckoutRepository get _repo {
    final repo = CheckoutRepository(_ref.read(graphQLClientProvider));
    repo.channel = _ref.read(channelProvider);
    repo.languageCode = SaleorConfig.languageCodeFor(_ref.read(localeProvider));
    return repo;
  }

  Future<void> _init() async {
    await _ref.read(bootstrapProvider.future);
    final prefs = await SharedPreferences.getInstance();
    final checkoutId = prefs.getString(_checkoutIdKey);
    if (checkoutId != null) {
      await _loadCheckout(checkoutId);
    }
  }

  Future<void> _loadCheckout(String id) async {
    try {
      final checkout = await _repo.fetchCheckout(id);
      if (checkout == null || checkout.lines.isEmpty) {
        await _clearStoredCheckout();
        state = const CartState();
        return;
      }
      state = CartState(checkout: checkout);
    } catch (_) {
      await _clearStoredCheckout();
      state = const CartState();
    }
  }

  Future<void> _saveCheckoutId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_checkoutIdKey, id);
  }

  Future<void> _clearStoredCheckout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_checkoutIdKey);
  }

  Future<void> addToCart(String variantId, {int quantity = 1}) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      Checkout checkout;
      if (state.checkout == null) {
        checkout = await _repo.createCheckout(
          lines: [
            {'variantId': variantId, 'quantity': quantity},
          ],
        );
        await _saveCheckoutId(checkout.id);
      } else {
        checkout = await _repo.addLines(
          state.checkout!.id,
          variantId,
          quantity,
        );
      }
      state = CartState(checkout: checkout);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> updateQuantity(String lineId, int quantity) async {
    if (state.checkout == null) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final checkout = quantity <= 0
          ? await _repo.removeLine(state.checkout!.id, lineId)
          : await _repo.updateLine(state.checkout!.id, lineId, quantity);
      if (checkout.lines.isEmpty) {
        await _clearStoredCheckout();
        state = const CartState();
      } else {
        state = CartState(checkout: checkout);
      }
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> removeLine(String lineId) async {
    if (state.checkout == null) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final checkout = await _repo.removeLine(state.checkout!.id, lineId);
      if (checkout.lines.isEmpty) {
        await _clearStoredCheckout();
        state = const CartState();
      } else {
        state = CartState(checkout: checkout);
      }
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> refreshCheckout() async {
    final id = state.checkout?.id;
    if (id == null) return;
    await _loadCheckout(id);
  }

  Future<Checkout> prepareAddress({
    required String email,
    required Map<String, dynamic> address,
  }) async {
    if (state.checkout == null) throw Exception('购物车为空');
    state = state.copyWith(loading: true, clearError: true);
    try {
      var checkout = state.checkout!;
      checkout = await _repo.updateEmail(checkout.id, email);
      checkout = await _repo.updateShippingAddress(checkout.id, address);
      checkout = await _repo.updateBillingAddress(checkout.id, address);
      state = CartState(checkout: checkout);
      return checkout;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<Checkout> selectShipping(String methodId) async {
    if (state.checkout == null) throw Exception('购物车为空');
    state = state.copyWith(loading: true, clearError: true);
    try {
      final checkout = await _repo.updateDeliveryMethod(
        state.checkout!.id,
        methodId,
      );
      state = CartState(checkout: checkout);
      return checkout;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<PaymentResult> pay({String? gatewayId}) async {
    if (state.checkout == null) throw Exception('购物车为空');
    state = state.copyWith(loading: true, clearError: true);

    try {
      final checkout = state.checkout!;
      final gateway =
          gatewayId ??
          (checkout.paymentGateways.isNotEmpty
              ? checkout.paymentGateways.first.id
              : null);
      if (gateway == null) {
        throw Exception('没有可用的支付方式，请在 Saleor 后台配置 Payment App');
      }

      final result = await _repo.initializePayment(checkout.id, gateway);

      // 支付成功后完成订单
      if (result.eventType == 'CHARGE_SUCCESS' ||
          result.eventType == 'AUTHORIZATION_SUCCESS') {
        final order = await _repo.completeCheckout(checkout.id);
        await _clearStoredCheckout();
        state = const CartState();
        return order;
      }

      // 返回支付初始化结果（可能需要 3DS 等额外步骤）
      return result;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      rethrow;
    }
  }

  Future<void> clearCart() async {
    await _clearStoredCheckout();
    state = const CartState();
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier(ref);
});
