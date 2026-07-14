import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/saleor_config.dart';
import '../models/market.dart';
import '../providers/cart_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/providers.dart';
import '../utils/app_messenger.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _urlController;
  late final TextEditingController _channelController;
  late final TextEditingController _bridgeController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: ref.read(apiUrlProvider));
    _channelController = TextEditingController(text: ref.read(channelProvider));
    _bridgeController = TextEditingController(
      text: ref.read(bridgeBaseUrlProvider),
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _channelController.dispose();
    _bridgeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final url = SaleorConfig.normalizeApiUrl(_urlController.text.trim());

    final channel = _channelController.text.trim();
    var bridge = _bridgeController.text.trim();
    if (bridge.endsWith('/')) bridge = bridge.substring(0, bridge.length - 1);

    ref.read(apiUrlProvider.notifier).state = url;
    ref.read(channelProvider.notifier).state = channel.isEmpty
        ? SaleorConfig.defaultChannel
        : channel;
    ref.read(bridgeBaseUrlProvider.notifier).state = bridge.isEmpty
        ? SaleorConfig.defaultBridgeBaseUrl
        : bridge;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saleor_api_url', url);
    await prefs.setString('saleor_channel', ref.read(channelProvider));
    await prefs.setString(
      'saleor_bridge_base_url',
      ref.read(bridgeBaseUrlProvider),
    );

    ref.invalidate(shopProvider);
    ref.invalidate(marketsProvider);
    ref.invalidate(categoriesProvider);
    ref.invalidate(cartProvider);
    ref.read(channelRevisionProvider.notifier).state++;
    ref.invalidate(meProvider);
    await ref.read(authServiceProvider).loadFromStorage();
    ref.read(authRevisionProvider.notifier).state++;

    if (mounted) {
      context.showAppMessage(ref.read(stringsProvider).settingsSaved);
    }
  }

  void _reset() {
    _urlController.text = SaleorConfig.defaultApiUrl;
    _channelController.text = SaleorConfig.defaultChannel;
    _bridgeController.text = SaleorConfig.defaultBridgeBaseUrl;
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final markets = ref.watch(marketsListProvider);
    return Scaffold(
      appBar: AppBar(title: Text(strings.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(strings.apiConfig, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _urlController,
            decoration: InputDecoration(
              labelText: strings.graphqlEndpoint,
              hintText: 'https://lynkvape.com/graphql/',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _channelController,
            decoration: const InputDecoration(
              labelText: 'Channel Slug',
              hintText: 'default-channel',
              border: OutlineInputBorder(),
            ),
          ),
          if (markets.length > 1) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<Market>(
              initialValue:
                  markets.any(
                    (market) => market.channel == _channelController.text,
                  )
                  ? markets.firstWhere(
                      (market) => market.channel == _channelController.text,
                    )
                  : null,
              decoration: InputDecoration(
                labelText: strings.marketSettings,
                border: const OutlineInputBorder(),
              ),
              items: markets
                  .map(
                    (market) => DropdownMenuItem(
                      value: market,
                      child: Text('${market.label} · ${market.currencyCode}'),
                    ),
                  )
                  .toList(),
              onChanged: (market) {
                if (market == null) return;
                _channelController.text = market.channel;
              },
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _bridgeController,
            decoration: InputDecoration(
              labelText: strings.chatMiddlewareUrl,
              hintText: 'http://188.165.254.15:8787',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton(
                onPressed: _reset,
                child: Text(strings.resetDefaults),
              ),
              const SizedBox(width: 12),
              FilledButton(onPressed: _save, child: Text(strings.save)),
            ],
          ),
        ],
      ),
    );
  }
}
