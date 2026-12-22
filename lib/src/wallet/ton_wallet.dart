import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import 'ton_derivation.dart';

/// Application-facing TON wallet API (balances, jettons, NFTs, transfers).
///
/// Configure a [TonQuickClient] with your [TonServiceProvider] (Toncenter,
/// TonAPI, or custom RPC) — the SDK never embeds API keys.
class TonWallet {
  TonWallet({
    required this.derived,
    required this.client,
  });

  final TonDerivedWallet derived;
  final TonQuickClient client;

  TonAddress get address => derived.address;

  TonPrivateKey get signer => derived.privateKey;

  WalletV4 get contract => derived.wallet;

  Future<BigInt> getBalance() => client.getBalance(derived.address);

  Future<AccountStateResponse> getAccountState() =>
      client.getAccountState(derived.address);
}