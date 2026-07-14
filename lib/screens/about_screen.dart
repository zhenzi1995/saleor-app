import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../widgets/common_widgets.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final shop = ref.watch(shopProvider);

    return Scaffold(
      appBar: AppBar(title: Text(strings.aboutTitle)),
      body: NeonPage(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1B2130), Color(0xFF10101A)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF2D3850)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PremiumIcon(
                    icon: Icons.storefront_outlined,
                    size: 64,
                    iconSize: 30,
                    color: Color(0xFF66F7FF),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    shop.maybeWhen(
                      data: (info) =>
                          info.name.isNotEmpty ? info.name : strings.brandFallback,
                      orElse: () => strings.brandFallback,
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    strings.brandDescription,
                    style: const TextStyle(
                      color: Color(0xFFB8BED2),
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _AboutSection(
              title: strings.brandPromise,
              items: [
                _AboutItem(
                  icon: Icons.verified_outlined,
                  title: strings.authenticTitle,
                  subtitle: strings.authenticDesc,
                ),
                _AboutItem(
                  icon: Icons.local_shipping_outlined,
                  title: strings.shippingTitle,
                  subtitle: strings.shippingDesc,
                ),
                _AboutItem(
                  icon: Icons.smoke_free_outlined,
                  title: strings.complianceTitle,
                  subtitle: strings.complianceDesc,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _AboutSection(
              title: strings.contactUs,
              items: [
                _AboutItem(
                  icon: Icons.language_outlined,
                  title: strings.officialWebsite,
                  subtitle: 'lynkvape.com',
                ),
                _AboutItem(
                  icon: Icons.support_agent_outlined,
                  title: strings.onlineSupport,
                  subtitle: strings.onlineSupportDesc,
                ),
                _AboutItem(
                  icon: Icons.hub_outlined,
                  title: strings.techPlatform,
                  subtitle: strings.techPlatformDesc,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.title, required this.items});

  final String title;
  final List<_AboutItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        NeonPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    indent: 70,
                    endIndent: 14,
                    color: Color(0xFF272737),
                  ),
                items[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AboutItem extends StatelessWidget {
  const _AboutItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minLeadingWidth: 0,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      leading: PremiumIcon(
        icon: icon,
        size: 42,
        iconSize: 21,
        color: const Color(0xFFFF4CB8),
      ),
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
    );
  }
}
