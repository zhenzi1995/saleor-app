import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../models/market.dart';
import '../providers/chat_config_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../utils/app_messenger.dart';
import '../widgets/common_widgets.dart';
import 'about_screen.dart';
import 'address_screen.dart';
import '../utils/open_login.dart';

class UsersScreen extends ConsumerWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(authRevisionProvider);
    final bootstrap = ref.watch(bootstrapProvider);
    final auth = ref.watch(authServiceProvider);
    final me = ref.watch(meProvider);
    final strings = ref.watch(stringsProvider);
    final currentMarket = ref.watch(currentMarketProvider);

    return NeonPage(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(meProvider);
          await ref.read(meProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
          children: [
            me.when(
              data: (user) => _ProfileHeader(
                name: user?.displayName ?? auth.email ?? strings.guestUser,
                email: user?.email ?? auth.email ?? strings.loginHint,
                isSignedIn: auth.isAuthenticated,
                loginLabel: strings.login,
                onLogin: () async {
                  final ok = await openLoginScreen(context, ref);
                  if (ok == true) {
                    ref.read(authRevisionProvider.notifier).state++;
                  }
                },
              ),
              loading: () => _ProfileHeader(
                name: auth.isAuthenticated
                    ? (auth.email ?? strings.syncing)
                    : (bootstrap.isLoading ? strings.syncing : strings.guestUser),
                email: auth.isAuthenticated
                    ? (auth.email ?? strings.syncingHint)
                    : (bootstrap.isLoading ? strings.syncingHint : strings.loginHint),
                isSignedIn: auth.isAuthenticated,
                loginLabel: strings.login,
                onLogin: auth.isAuthenticated
                    ? null
                    : () async {
                        final ok = await openLoginScreen(context, ref);
                        if (ok == true) {
                          ref.read(authRevisionProvider.notifier).state++;
                        }
                      },
              ),
              error: (error, stackTrace) => _ProfileHeader(
                name: auth.email ?? strings.accountError,
                email: strings.refreshOrRelogin,
                isSignedIn: auth.isAuthenticated,
                loginLabel: strings.login,
              ),
            ),
            const SizedBox(height: 16),
            NeonPanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ProfileTile(
                    icon: Icons.location_on_outlined,
                    color: const Color(0xFFFFE878),
                    title: strings.shippingAddress,
                    subtitle: strings.shippingAddressHint,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AddressScreen(),
                        ),
                      );
                    },
                  ),
                  const _DividerLine(),
                  _ProfileTile(
                    icon: Icons.info_outline,
                    color: const Color(0xFF66F7FF),
                    title: strings.aboutUs,
                    subtitle: strings.aboutUsHint,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AboutScreen()),
                      );
                    },
                  ),
                  const _DividerLine(),
                  _ProfileTile(
                    icon: Icons.language,
                    color: const Color(0xFF55F0A6),
                    title: strings.languageSettings,
                    subtitle: strings.languageSettingsHint,
                    trailing: Text(
                      ref.watch(localeProvider).label,
                      style: const TextStyle(
                        color: Color(0xFF8F92A8),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    onTap: () => _showLanguageSheet(context, ref),
                  ),
                  const _DividerLine(),
                  _ProfileTile(
                    icon: Icons.public,
                    color: const Color(0xFF66F7FF),
                    title: strings.marketSettings,
                    subtitle: strings.marketSettingsHint,
                    trailing: Text(
                      currentMarket.label,
                      style: const TextStyle(
                        color: Color(0xFF8F92A8),
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    onTap: () => _showMarketSheet(context, ref),
                  ),
                  if (auth.isAuthenticated) ...[
                    const _DividerLine(),
                    _ProfileTile(
                      icon: Icons.logout,
                      color: const Color(0xFFFF4E7A),
                      title: strings.signOut,
                      subtitle: strings.signOutHint,
                      onTap: () async {
                        await ref.read(authServiceProvider).signOut();
                        ref.invalidate(meProvider);
                        ref.invalidate(chatConfigProvider);
                        ref.read(authRevisionProvider.notifier).state++;
                        if (context.mounted) {
                          context.showAppMessage(strings.signedOut);
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageSheet(BuildContext context, WidgetRef ref) {
    final strings = ref.read(stringsProvider);
    final current = ref.read(localeProvider);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11111F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.selectLanguage,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              ...AppLanguage.values.map(
                (lang) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    lang == current
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    color: lang == current
                        ? const Color(0xFF55F0A6)
                        : const Color(0xFF8F92A8),
                  ),
                  title: Text(
                    lang.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onTap: () async {
                    await ref.read(localeProvider.notifier).setLanguage(lang);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMarketSheet(BuildContext context, WidgetRef ref) {
    final strings = ref.read(stringsProvider);
    final markets = ref.read(marketsListProvider);
    final current = ref.read(currentMarketProvider);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11111F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.selectMarket,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              ...markets.map(
                (market) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    market.channel == current.channel
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    color: market.channel == current.channel
                        ? const Color(0xFF55F0A6)
                        : const Color(0xFF8F92A8),
                  ),
                  title: Text(
                    market.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    market.subtitle,
                    style: const TextStyle(
                      color: Color(0xFF8F92A8),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () async {
                    await _switchMarket(ref, market);
                    if (context.mounted) {
                      Navigator.of(context).pop();
                      context.showAppMessage(strings.marketChanged);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _switchMarket(WidgetRef ref, Market market) async {
    ref.read(channelProvider.notifier).state = market.channel;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saleor_channel', market.channel);

    // Auto-switch language: US/EU → English, Japan → Japanese
    final targetLang = switch (market.countryCode) {
      'US' || 'EU' => AppLanguage.en,
      'JP' => AppLanguage.ja,
      _ => null,
    };
    if (targetLang != null) {
      await ref.read(localeProvider.notifier).setLanguage(targetLang);
    }

    ref.invalidate(shopProvider);
    ref.invalidate(categoriesProvider);
    ref.invalidate(cartProvider);
    ref.invalidate(chatConfigProvider);
    ref.read(channelRevisionProvider.notifier).state++;
    await ref.read(authServiceProvider).loadFromStorage();
    ref.invalidate(meProvider);
    ref.read(authRevisionProvider.notifier).state++;
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.email,
    required this.isSignedIn,
    required this.loginLabel,
    this.onLogin,
  });

  final String name;
  final String email;
  final bool isSignedIn;
  final String loginLabel;
  final VoidCallback? onLogin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B2130), Color(0xFF10101A)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF2D3850)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x6600F5FF),
            blurRadius: 26,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Row(
        children: [
          PremiumIcon(
            icon: isSignedIn ? Icons.person : Icons.person_add_alt_1,
            size: 58,
            iconSize: 28,
            color: const Color(0xFF66F7FF),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (name.trim().isNotEmpty && name != email)
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                if (name.trim().isNotEmpty && name != email)
                  const SizedBox(height: 4),
                Text(
                  email,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: name == email
                        ? Colors.white
                        : const Color(0xFFB8BED2),
                    fontSize: name == email ? 16 : 13,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (!isSignedIn && onLogin != null) ...[
            const SizedBox(width: 10),
            FilledButton(onPressed: onLogin, child: Text(loginLabel)),
          ],
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minLeadingWidth: 0,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      leading: PremiumIcon(icon: icon, size: 42, iconSize: 21, color: color),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 15,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: Color(0xFF8F92A8),
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
      trailing: trailing == null
          ? const Icon(Icons.chevron_right, color: Color(0xFF8F92A8))
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                trailing!,
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, color: Color(0xFF8F92A8)),
              ],
            ),
      onTap: onTap,
    );
  }
}

class _DividerLine extends StatelessWidget {
  const _DividerLine();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      indent: 70,
      endIndent: 14,
      color: Color(0xFF272737),
    );
  }
}
