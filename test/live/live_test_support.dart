// Shared HTTP + network fixtures for live integration tests.
// ignore_for_file: avoid_print

import 'dart:io';

import 'package:blockchain_utils/blockchain_utils.dart';
import 'package:http/http.dart' as http;
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

/// Testnet account with indexed jettons + NFTs (TonAPI fixture, Dec 2025).
const liveTestnetAssetOwnerRaw =
    '0:66CD6E30625156D2D881823E6C3F50A04A52DD62CF95A633D633BA0F60F61640';

/// "Test Token" (TST) jetton master on testnet.
const liveTestnetJettonMasterTst =
    '0:6470daa8f43fdf0068fc6930ba4e09fbeb9f479b241917277cc4c5d282155bcd';

/// Sample NFT item owned by [liveTestnetAssetOwnerRaw] on testnet.
const liveTestnetNftItem =
    '0:2564dbe198b4c65a98a2d3fb22824c81d9db67baab8a94a1300452c6dd2c0df0';

class LiveNetConfig {
  final String tonApiUrl;
  final String tonCenterUrl;
  final String? tonCenterKey;
  final String walletRaw;
  final String electorRaw;
  final int globalId;
  final bool isTestnet;

  const LiveNetConfig({
    required this.tonApiUrl,
    required this.tonCenterUrl,
    required this.tonCenterKey,
    required this.walletRaw,
    required this.electorRaw,
    required this.globalId,
    required this.isTestnet,
  });

  static LiveNetConfig get current {
    if (Platform.environment['TON_NET'] == 'testnet') {
      return LiveNetConfig(
        tonApiUrl: 'https://testnet.tonapi.io',
        tonCenterUrl: 'https://testnet.toncenter.com',
        tonCenterKey:
            Platform.environment['TONCENTER_TESTNET_API_KEY'] ??
            'd3800f756738ac7b39599914b8a84465960ff869f555c2317664c9a62529baf3',
        walletRaw:
            '-1:4F253F553F76E154304A0DAE60CBB0E65BEE39ADE95D3C135727738F3C4559C1',
        electorRaw:
            '-1:3333333333333333333333333333333333333333333333333333333333333333',
        globalId: -3,
        isTestnet: true,
      );
    }
    return LiveNetConfig(
      tonApiUrl: 'https://tonapi.io',
      tonCenterUrl: 'https://toncenter.com',
      tonCenterKey: Platform.environment['TONCENTER_API_KEY'],
      walletRaw:
          '0:66CD6E30625156D2D881823E6C3F50A04A52DD62CF95A633D633BA0F60F61640',
      electorRaw:
          '-1:3333333333333333333333333333333333333333333333333333333333333333',
      globalId: -239,
      isTestnet: false,
    );
  }

  static LiveNetConfig get testnetOnly => LiveNetConfig(
        tonApiUrl: 'https://testnet.tonapi.io',
        tonCenterUrl: 'https://testnet.toncenter.com',
        tonCenterKey: Platform.environment['TONCENTER_TESTNET_API_KEY'] ??
            'd3800f756738ac7b39599914b8a84465960ff869f555c2317664c9a62529baf3',
        walletRaw: liveTestnetAssetOwnerRaw,
        electorRaw:
            '-1:3333333333333333333333333333333333333333333333333333333333333333',
        globalId: -3,
        isTestnet: true,
      );
}

class LiveHttpService with TonServiceProvider {
  LiveHttpService(this.net, {http.Client? client})
      : client = client ?? http.Client();

  final LiveNetConfig net;
  final http.Client client;
  static const _timeout = Duration(seconds: 45);
  static DateTime _lastTonCenterCall = DateTime.fromMillisecondsSinceEpoch(0);

  static Future<void> paceTonCenter() async {
    final wait = const Duration(milliseconds: 1200) -
        DateTime.now().difference(_lastTonCenterCall);
    if (!wait.isNegative) await Future.delayed(wait);
    _lastTonCenterCall = DateTime.now();
  }

  @override
  Future<BaseServiceResponse> doRequest(
    TonRequestDetails params, {
    Duration? timeout,
  }) async {
    final uri = params.api == TonApiType.tonApi
        ? params.encodeUrl(net.tonApiUrl)
        : params.encodeUrl(net.tonCenterUrl);
    final key = net.tonCenterKey;
    final headers = {
      ...params.headers,
      if (params.api.isTonCenter && key != null) 'X-API-Key': key,
    };
    Future<http.Response> send() => params.requestMethod.isPost
        ? client.post(uri, headers: headers, body: params.encodeBody())
        : client.get(uri, headers: headers);
    for (var attempt = 0; ; attempt++) {
      if (params.api.isTonCenter) await paceTonCenter();
      final response =
          await send().timeout(timeout ?? _timeout);
      if (response.statusCode != 429 || attempt >= 3) {
        return params.toResponse(
          response.bodyBytes,
          statusCode: response.statusCode,
        );
      }
      await Future.delayed(Duration(seconds: 2 * (attempt + 1)));
    }
  }

  @override
  final TonApiType api = TonApiType.tonApi;
}

LiveQuickClients createLiveClients(LiveNetConfig net) {
  final service = LiveHttpService(net);
  final tonApi = TonProvider(service, TonApiType.tonApi);
  final tonCenter = TonProvider(service, TonApiType.tonCenter);
  return LiveQuickClients(
    service: service,
    tonCenter: DefaultTonQuickClient(provider: tonCenter),
    tonApi: DefaultTonQuickClient(
      provider: tonApi,
      availableProviders: const [TonApiType.tonApi],
    ),
    tonCenterOnly: DefaultTonQuickClient(
      provider: tonCenter,
      availableProviders: const [TonApiType.tonCenter],
    ),
  );
}

class LiveQuickClients {
  LiveQuickClients({
    required this.service,
    required this.tonCenter,
    required this.tonApi,
    required this.tonCenterOnly,
  });

  final LiveHttpService service;
  final TonQuickClient tonCenter;
  final TonQuickClient tonApi;
  final TonQuickClient tonCenterOnly;

  void close() => service.client.close();
}

/// Example testnet signing wallet (same entropy as `TestWallet` seed 122).
TonWalletBinding liveExampleSigningBinding() {
  blockchainUtils.setDartApi();
  final hd = Bip32Slip10Ed25519.fromSeed(List<int>.filled(32, 122))
      .childKey(Bip32KeyIndex.hardenIndex(0));
  final privateKey = TonPrivateKey.fromBytes(hd.privateKey.toBytes());
  return TonWalletBinding.fromKeys(
    privateKey: privateKey,
    config: TonWalletConfig.testnetV4,
  );
}