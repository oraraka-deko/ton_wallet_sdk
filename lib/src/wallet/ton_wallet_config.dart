import 'package:ton_wallet_sdk/src/contracts/core/core/chain.dart';
import 'package:ton_wallet_sdk/src/contracts/wallet_contracts/core/versioned/versioned_wallet.dart';

/// TON wallet contract and network display options.
class TonWalletConfig {
  const TonWalletConfig({
    this.walletVersion = WalletVersion.v4,
    this.subWalletId,
    this.workchain = TonWorkChain.basechain,
    this.testnet = false,
    this.bounceableAddress = false,
    this.v5SubwalletNumber = 0,
  });

  /// Wallet revision (V3R2, V4, and V5R1 are typical for end-user wallets).
  final WalletVersion walletVersion;

  /// Optional explicit subwallet id (V3+). When null, the SDK default applies.
  final int? subWalletId;

  final TonWorkChain workchain;
  final bool testnet;
  final bool bounceableAddress;

  /// Passed to [WalletV5R1.create] as [V5R1ClientContext.subwalletNumber].
  final int v5SubwalletNumber;

  TonChainId get chainId =>
      testnet ? TonChainId.testnet : TonChainId.mainnet;

  TonWalletConfig copyWith({
    WalletVersion? walletVersion,
    int? subWalletId,
    TonWorkChain? workchain,
    bool? testnet,
    bool? bounceableAddress,
    int? v5SubwalletNumber,
  }) {
    return TonWalletConfig(
      walletVersion: walletVersion ?? this.walletVersion,
      subWalletId: subWalletId ?? this.subWalletId,
      workchain: workchain ?? this.workchain,
      testnet: testnet ?? this.testnet,
      bounceableAddress: bounceableAddress ?? this.bounceableAddress,
      v5SubwalletNumber: v5SubwalletNumber ?? this.v5SubwalletNumber,
    );
  }

  static const TonWalletConfig mainnetV4 = TonWalletConfig();
  static const TonWalletConfig testnetV4 =
      TonWalletConfig(testnet: true);
}