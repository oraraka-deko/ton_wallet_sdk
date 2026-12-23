import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import 'ton_wallet_config.dart';

/// Version-aware wallet contract + signing keys (single sub-wallet).
class TonWalletBinding {
  TonWalletBinding({
    required this.config,
    required this.privateKey,
    required this.publicKey,
    required this.contract,
  });

  final TonWalletConfig config;
  final TonPrivateKey privateKey;
  final TonPublicKey publicKey;
  final VersionedWalletContract contract;

  WalletVersion get walletVersion => config.walletVersion;

  TonAddress get address => contract.address;

  /// Builds a binding from a derived Ed25519 key and [config].
  factory TonWalletBinding.fromKeys({
    required TonPrivateKey privateKey,
    required TonWalletConfig config,
  }) {
    final publicKey = privateKey.toPublicKey();
    final pubBytes = publicKey.toBytes();
    final chainId = config.chainId;
    final workchain = config.workchain;
    final bounce = config.bounceableAddress;
    final sub = config.subWalletId;

    final VersionedWalletContract contract = switch (config.walletVersion) {
      WalletVersion.v3R2 => WalletV3R2.create(
          workchain: workchain,
          chainId: chainId,
          publicKey: pubBytes,
          subWalletId: sub,
          bounceableAddress: bounce,
        ),
      WalletVersion.v4 => WalletV4.create(
          workchain: workchain,
          chainId: chainId,
          publicKey: pubBytes,
          subWalletId: sub,
          bounceableAddress: bounce,
        ),
      WalletVersion.v5R1 => WalletV5R1.create(
          workchain: workchain,
          chainId: chainId,
          publicKey: pubBytes,
          bounceableAddress: bounce,
          context: V5R1ClientContext(
            subwalletNumber: config.v5SubwalletNumber,
            chainId: chainId,
            workchain: workchain,
          ),
        ),
      _ => throw ArgumentError(
          'TonWalletBinding supports v3R2, v4, and v5R1; got '
          '${config.walletVersion.name}.',
        ),
    };

    return TonWalletBinding(
      config: config,
      privateKey: privateKey,
      publicKey: publicKey,
      contract: contract,
    );
  }

  /// Sends native TON (nanotons) in one internal transfer.
  Future<String> sendTon({
    required TonAddress recipient,
    required BigInt amountNanoton,
    required TonQuickClient client,
    String? memo,
    bool? bounce,
    TonTransactionAction action = TonTransactionAction.broadcast,
    OnEstimateFee? onEstimateFee,
  }) {
    final message = TonHelper.internal(
      destination: recipient,
      amount: amountNanoton,
      memo: memo,
      bounce: bounce ?? recipient.isBounceable,
    );
    return _sendActions(
      client: client,
      actions: [OutActionSendMsg(outMessage: message)],
      action: action,
      onEstimateFee: onEstimateFee,
    );
  }

  Future<String> _sendActions({
    required TonQuickClient client,
    required List<OutActionSendMsg> actions,
    TonTransactionAction action = TonTransactionAction.broadcast,
    OnEstimateFee? onEstimateFee,
  }) {
    if (contract is WalletV5R1) {
      return (contract as WalletV5R1).sendTransfer(
        params: VersionedV5TransferParams.external(
          signer: privateKey,
          messages: actions,
        ),
        client: client,
        action: action,
        onEstimateFee: onEstimateFee,
      );
    }
    return contract.sendTransfer(
      params: VersionedTransferParams(
        privateKey: privateKey,
        messages: actions,
      ),
      client: client,
      action: action,
      onEstimateFee: onEstimateFee,
    );
  }

  /// Signing params for jetton/NFT contracts owned by this wallet.
  WalletContractTransferParams signerParams() {
    if (contract is WalletV5R1) {
      return VersionedV5TransferParams.external(signer: privateKey);
    }
    return VersionedTransferParams(privateKey: privateKey);
  }

  WalletContract<ContractState, WalletContractTransferParams> get asOwner =>
      contract;
}