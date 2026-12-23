import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import '../models/asset.dart';
import 'ton_derivation.dart';

/// Application-facing TON wallet API (balances, transfers, jettons, NFTs).
class TonWallet {
  TonWallet({
    required this.derived,
    required this.client,
  });

  final TonDerivedWallet derived;
  final TonQuickClient client;

  TonWalletBinding get binding => derived.binding;

  TonAddress get address => derived.address;

  TonPrivateKey get signer => derived.privateKey;

  VersionedWalletContract get contract => derived.contract;

  WalletVersion get walletVersion => binding.walletVersion;

  Future<BigInt> getBalance() => client.getBalance(derived.address);

  Future<AccountStateResponse> getAccountState() =>
      client.getAccountState(derived.address);

  Future<int> getSeqno() => client.getWalletSeqno(derived.address);

  /// Sends [amountNanoton] to [recipient] (integer nanotons).
  Future<String> sendTon({
    required String recipient,
    required BigInt amountNanoton,
    String? memo,
    bool? bounce,
    TonTransactionAction action = TonTransactionAction.broadcast,
  }) async {
    final dest = TonAddress(recipient);
    return binding.sendTon(
      recipient: dest,
      amountNanoton: amountNanoton,
      client: client,
      memo: memo,
      bounce: bounce,
      action: action,
    );
  }

  /// Lists jetton balances for this wallet (indexer-backed metadata may be
  /// unverified — check [TonJettonBalance] fields and contract addresses).
  Future<List<TonJettonBalance>> getJettons({int? limit, int? offset}) {
    return client.getAccountJettons(
      owner: derived.account.address,
      limit: limit,
      offset: offset,
    );
  }

  /// Transfers fungible jettons from this wallet.
  Future<String> transferJetton({
    required String jettonMasterAddress,
    required String recipientAddress,
    required BigInt jettonAmount,
    BigInt? forwardTonAmount,
    BigInt? attachedTon,
  }) async {
    final forward = forwardTonAmount ?? BigInt.zero;
    final tonAttached = attachedTon ?? TonHelper.toNanoGrams('0.05');
    final master = TonAddress(jettonMasterAddress);
    final minter = await JettonMinter.fromAddress(
      address: master,
      owner: binding.asOwner,
      client: client,
    );
    final jettonWallet = await minter.getJettonWalletContract(
      client: client,
      owner: binding.asOwner,
    );
    return jettonWallet.sendOperation(
      signerParams: binding.signerParams(),
      client: client,
      amount: tonAttached,
      operation: JettonWalletTransfer(
        amount: jettonAmount,
        destination: TonAddress(recipientAddress),
        forwardTonAmount: forward,
        responseDestination: derived.address,
      ),
    );
  }

  /// NFT items owned by this wallet (indexer / API metadata).
  Future<List<TonNftItemSummary>> getNFTs({int? limit, int? offset}) {
    return client.getAccountNfts(
      owner: derived.account.address,
      limit: limit,
      offset: offset,
    );
  }

  /// Transfers an NFT item to [newOwnerAddress].
  Future<String> transferNFT({
    required String nftItemAddress,
    required String newOwnerAddress,
    BigInt? forwardAmount,
    BigInt? attachedTon,
  }) async {
    final forward = forwardAmount ?? BigInt.zero;
    final tonAttached = attachedTon ?? TonHelper.toNanoGrams('0.05');
    final item = await NFTItemContract.fromAddress(
      owner: binding.asOwner,
      address: TonAddress(nftItemAddress),
      client: client,
    );
    return item.sendOperation(
      params: binding.signerParams(),
      client: client,
      amount: tonAttached,
      operation: NFTItemTransfer(
        newOwnerAddress: TonAddress(newOwnerAddress),
        forwardAmount: forward,
      ),
    );
  }

  /// Recent account transactions (newest first when supported by the API).
  Future<List<TonTransactionSummary>> getTransactions({
    int limit = 20,
    int offset = 0,
  }) {
    return client.getAccountTransactions(
      account: derived.account.address,
      limit: limit,
      offset: offset,
    );
  }

  /// Maps a jetton row to the unified [Asset] model.
  Asset jettonAsAsset(TonJettonBalance jetton) {
    final networkId = binding.config.testnet ? 'ton-testnet' : 'ton';
    return Asset(
      id: '${networkId}:jetton:${jetton.minter}',
      networkId: networkId,
      symbol: jetton.symbol ?? 'JETTON',
      name: jetton.name ?? 'Jetton',
      decimals: jetton.decimals ?? 9,
      type: AssetType.jetton,
      contractAddress: jetton.minter,
      imageUrl: jetton.image,
      verifiedMetadata: false,
    );
  }

  Asset nativeTonAsset() {
    final networkId = binding.config.testnet ? 'ton-testnet' : 'ton';
    return Asset(
      id: '$networkId:native',
      networkId: networkId,
      symbol: 'TON',
      name: 'Toncoin',
      decimals: 9,
      type: AssetType.native,
      verifiedMetadata: true,
    );
  }
}