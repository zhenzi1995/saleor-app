import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../providers/chat_config_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../widgets/common_widgets.dart';
import 'cart_screen.dart';
import 'chat_screen.dart';
import 'orders_screen.dart';
import 'products_screen.dart';
import 'users_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _index = 0;
  final _chatKey = GlobalKey<ChatScreenState>();

  String _title(AppStrings strings) {
    switch (_index) {
      case 1:
        return strings.tabOrders;
      case 2:
        return strings.tabSupport;
      case 3:
        return strings.tabProfile;
      default:
        return strings.titleProducts;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(authRevisionProvider);
    final auth = ref.watch(authServiceProvider);
    if (auth.isAuthenticated) {
      ref.watch(chatConfigProvider);
    }
    ref.listen(homeTabRequestProvider, (_, next) {
      if (next != null) {
        setState(() => _index = next);
        ref.read(homeTabRequestProvider.notifier).state = null;
      }
    });
    final chatWebViewSuspended = ref.watch(chatWebViewSuspendedProvider);
    final cart = ref.watch(cartProvider);
    final strings = ref.watch(stringsProvider);

    final shell = Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: 24,
        title: _index == 0
            ? const LynkVapeBrand(height: 42)
            : Text(_title(strings)),
        actions: [
          if (_index == 2)
            IconButton(
              tooltip: strings.refresh,
              onPressed: () => _chatKey.currentState?.reload(),
              icon: const Icon(Icons.refresh),
            ),
          if (_index == 0)
            Badge(
              isLabelVisible: cart.itemCount > 0,
              label: Text('${cart.itemCount}'),
              child: AccentIconButton(
                icon: Icons.local_mall_outlined,
                tooltip: strings.cartTitle,
                color: const Color(0xFF66F7FF),
                onPressed: () {
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const CartScreen()));
                },
              ),
            ),
          const SizedBox(width: 16),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          ProductsScreen(active: _index == 0),
          OrdersScreen(active: _index == 1),
          chatWebViewSuspended
              ? const SizedBox.shrink()
              : ChatScreen(key: _chatKey, embedded: true, active: _index == 2),
          const UsersScreen(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 66,
          decoration: const BoxDecoration(
            color: Color(0xFF090911),
            border: Border(top: BorderSide(color: Color(0xFF202033))),
          ),
          child: Row(
            children: [
              _BottomTab(
                label: strings.tabProducts,
                icon: Icons.bolt_outlined,
                selectedIcon: Icons.bolt,
                selected: _index == 0,
                color: const Color(0xFF66F7FF),
                onTap: () => setState(() => _index = 0),
              ),
              _BottomTab(
                label: strings.tabOrders,
                icon: Icons.assignment_turned_in_outlined,
                selectedIcon: Icons.assignment_turned_in,
                selected: _index == 1,
                color: const Color(0xFFFFE878),
                onTap: () => setState(() => _index = 1),
              ),
              _BottomTab(
                label: strings.tabSupport,
                icon: Icons.support_agent_outlined,
                selectedIcon: Icons.support_agent,
                selected: _index == 2,
                color: const Color(0xFF55F0A6),
                onTap: () => setState(() => _index = 2),
              ),
              _BottomTab(
                label: strings.tabProfile,
                icon: Icons.person_outline,
                selectedIcon: Icons.person,
                selected: _index == 3,
                color: const Color(0xFFFF4CB8),
                onTap: () => setState(() => _index = 3),
              ),
            ],
          ),
        ),
      ),
    );

    // iOS Web Clip / PWA 全屏：避免刘海区遮挡 AppBar
    if (kIsWeb) {
      return SafeArea(top: true, bottom: false, child: shell);
    }
    return shell;
  }
}

class _BottomTab extends StatelessWidget {
  const _BottomTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeColor = selected ? color : const Color(0xFF9EA3B8);
    return Expanded(
      child: InkResponse(
        onTap: onTap,
        containedInkWell: false,
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        hoverColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (selected)
              PremiumIcon(
                icon: selectedIcon,
                size: 32,
                iconSize: 17,
                color: color,
              )
            else
              Icon(icon, color: activeColor, size: 26),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: activeColor,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
