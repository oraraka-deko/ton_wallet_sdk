import 'package:ton_wallet_sdk/src/network/http_ton_service_provider.dart';
import 'package:ton_wallet_sdk/src/network/ton_network_config.dart';
import 'package:ton_wallet_sdk/src/provider/api/client/client.dart';
import 'package:ton_wallet_sdk/src/provider/core/core.dart';
import 'package:ton_wallet_sdk/src/provider/provider/provider.dart';

/// Builds a [TonQuickClient] from [TonNetworkConfig].
TonQuickClient createTonQuickClient(TonNetworkConfig config) {
  final service = HttpTonServiceProvider(
    tonCenterUrl: config.tonCenterUrl,
    tonApiUrl: config.tonApiUrl,
    api: config.preferredApi,
    tonCenterApiKey: config.tonCenterApiKey,
    requestTimeout: config.requestTimeout,
  );
  final provider = TonProvider(service, config.preferredApi);
  return DefaultTonQuickClient(
    provider: provider,
    availableProviders: [
      config.preferredApi,
      config.preferredApi == TonApiType.tonCenter
          ? TonApiType.tonApi
          : TonApiType.tonCenter,
    ],
  );
}