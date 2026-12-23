import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import 'mnemonic_profile.dart';
import 'network_id.dart';
import 'ton_derivation.dart';
import 'wallet_account.dart';

/// Application-facing TON wallet API (balances, transfers, jettons, NFTs).
class TonWallet {
  TonWallet._({
    required this.client,
    this.derived,
    this.watchOwnerAddress,
    this.watchTestnet = false,
  }) : assert(derived != null || watchOwnerAddress != null);

  /// Hot wallet with derived keys.
  factory TonWallet({
    required TonDerivedWallet derived,
    required TonQuickClient client,
  }) {
    return TonWallet._(derived: derived, client: client);
  }

  /// Read-only facade for indexer calls (jettons, NFTs, history).
  factory TonWallet.watch({
    required String ownerAddress,
    required TonQuickClient client,
    bool testnet = false,
  }) {
    return TonWallet._(
      client: client,
      watchOwnerAddress: ownerAddress,
      watchTestnet: testnet,
    );
  }

  /// Testing / custom binding without a mnemonic profile.
  factory TonWallet.fromBinding({
    required TonWalletBinding binding,
    required TonQuickClient client,
  }) {
    final friendly =
        binding.address.toFriendly(testOnly: binding.config.testnet);
    return TonWallet._(
      client: client,
      derived: TonDerivedWallet(
        account: WalletAccount(
          networkId: NetworkId.ton,
          address: friendly.toString(),
          derivationPath: 'n/a',
          publicKeyHex: binding.publicKey.toHex(),
          privateKeyHex: binding.privateKey.toHex(),
        ),
        binding: binding,
        mnemonicProfile: MnemonicProfile.tonNative,
      ),
    );
  }

  final TonDerivedWallet? derived;
  final TonQuickClient client;
  final String? watchOwnerAddress;
  final bool watchTestnet;

  bool get isWatchOnly => derived == null;

  TonWalletBinding get binding {
    _requireSigner();
    return derived!.binding;
  }

  String get _ownerAddress =>
      derived?.account.address ?? watchOwnerAddress!;

  bool get _isTestnet =>
      derived?.binding.config.testnet ?? watchTestnet;

  TonAddress get address {
    if (derived != null) return derived!.address;
    return TonAddress(_ownerAddress);
  }

  TonPrivateKey get signer {
    _requireSigner();
    return derived!.privateKey;
  }

  VersionedWalletContract get contract {
    _requireSigner();
    return derived!.contract;
  }

  WalletVersion get walletVersion => binding.walletVersion;

  void _requireSigner() {
    if (isWatchOnly) {
      throw StateError('Operation requires a signing wallet, not watch-only.');
    }
  }

  Future<BigInt> getBalance() => client.getBalance(address);

  Future<AccountStateResponse> getAccountState() =>
      client.getAccountState(address);

  Future<int> getSeqno() {
    _requireSigner();
    return client.getWalletSeqno(derived!.address);
  }

  Future<String> sendTon({
    required String recipient,
    required BigInt amountNanoton,
    String? memo,
    bool? bounce,
    TonTransactionAction action = TonTransactionAction.broadcast,
  }) async {
    _requireSigner();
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

  Future<List<TonJettonBalance>> getJettons({int? limit, int? offset}) {
    return client.getAccountJettons(
      owner: _ownerAddress,
      limit: limit,
      offset: offset,
    );
  }

  Future<String> transferJetton({
    required String jettonMasterAddress,
    required String recipientAddress,
    required BigInt jettonAmount,
    BigInt? forwardTonAmount,
    BigInt? attachedTon,
    TonTransactionAction action = TonTransactionAction.broadcast,
  }) async {
    _requireSigner();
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
      action: action,
      operation: JettonWalletTransfer(
        amount: jettonAmount,
        destination: TonAddress(recipientAddress),
        forwardTonAmount: forward,
        responseDestination: derived!.address,
      ),
    );
  }

  Future<List<TonNftItemSummary>> getNFTs({int? limit, int? offset}) {
    return client.getAccountNfts(
      owner: _ownerAddress,
      limit: limit,
      offset: offset,
    );
  }

  Future<String> transferNFT({
    required String nftItemAddress,
    required String newOwnerAddress,
    BigInt? forwardAmount,
    BigInt? attachedTon,
    TonTransactionAction action = TonTransactionAction.broadcast,
  }) async {
    _requireSigner();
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
      action: action,
      operation: NFTItemTransfer(
        newOwnerAddress: TonAddress(newOwnerAddress),
        forwardAmount: forward,
      ),
    );
  }

  Future<List<TonTransactionSummary>> getTransactions({
    int limit = 20,
    int offset = 0,
  }) {
    return client.getAccountTransactions(
      account: _ownerAddress,
      limit: limit,
      offset: offset,
    );
  }

  Asset jettonAsAsset(TonJettonBalance jetton) {
    final networkId = _isTestnet ? 'ton-testnet' : 'ton';
    return Asset(
      id: '$networkId:jetton:${jetton.minter}',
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
    final networkId = _isTestnet ? 'ton-testnet' : 'ton';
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