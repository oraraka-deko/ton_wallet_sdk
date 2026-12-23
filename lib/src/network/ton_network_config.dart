import 'package:ton_wallet_sdk/src/provider/core/core.dart';

/// RPC endpoints for TON indexers (Toncenter / TonAPI). No secrets here.
class TonNetworkConfig {
  const TonNetworkConfig({
    required this.tonCenterUrl,
    required this.tonApiUrl,
    this.testnet = false,
    this.tonCenterApiKey,
    this.preferredApi = TonApiType.tonCenter,
    this.requestTimeout = const Duration(seconds: 30),
  });

  final String tonCenterUrl;
  final String tonApiUrl;
  final bool testnet;
  final String? tonCenterApiKey;
  final TonApiType preferredApi;
  final Duration requestTimeout;

  factory TonNetworkConfig.mainnet({
    String? tonCenterApiKey,
    TonApiType preferredApi = TonApiType.tonCenter,
  }) {
    return TonNetworkConfig(
      tonCenterUrl: 'https://toncenter.com',
      tonApiUrl: 'https://tonapi.io',
      tonCenterApiKey: tonCenterApiKey,
      preferredApi: preferredApi,
    );
  }

  factory TonNetworkConfig.testnet({
    String? tonCenterApiKey,
    TonApiType preferredApi = TonApiType.tonCenter,
  }) {
    return TonNetworkConfig(
      tonCenterUrl: 'https://testnet.toncenter.com',
      tonApiUrl: 'https://testnet.tonapi.io',
      testnet: true,
      tonCenterApiKey: tonCenterApiKey,
      preferredApi: preferredApi,
    );
  }
}