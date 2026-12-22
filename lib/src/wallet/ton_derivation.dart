import 'package:blockchain_utils/blockchain_utils.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import 'derivation_profile.dart';
import 'mnemonic_profile.dart';
import 'network_id.dart';
import 'wallet_account.dart';

/// TON key material and wallet contract handle for one sub-wallet.
class TonDerivedWallet {
  TonDerivedWallet({
    required this.account,
    required this.privateKey,
    required this.publicKey,
    required this.wallet,
    required this.mnemonicProfile,
  });

  final WalletAccount account;
  final TonPrivateKey privateKey;
  final TonPublicKey publicKey;
  final WalletV4 wallet;
  final MnemonicProfile mnemonicProfile;

  TonAddress get address => wallet.address;
}

/// Derives TON keys for the supported mnemonic profiles.
class TonDerivationService {
  const TonDerivationService();

  TonDerivedWallet fromMnemonic({
    required List<String> mnemonicWords,
    required MnemonicProfile profile,
    String password = '',
    String passphrase = '',
    DerivationProfile derivation = const DerivationProfile(
      networkId: NetworkId.ton,
      pathTemplate: "m/44'/607'/0'",
    ),
    int subWalletId = 0,
    bool bounceableAddress = false,
    bool testnet = false,
  }) {
    switch (profile) {
      case MnemonicProfile.tonNative:
        return _fromTonNative(
          mnemonicWords: mnemonicWords,
          password: password,
          derivation: derivation,
          subWalletId: subWalletId,
          bounceableAddress: bounceableAddress,
          testnet: testnet,
        );
      case MnemonicProfile.bip39TonEd25519:
        return _fromBip39Ed25519(
          mnemonicWords: mnemonicWords,
          passphrase: passphrase,
          derivation: derivation,
          subWalletId: subWalletId,
          bounceableAddress: bounceableAddress,
          testnet: testnet,
        );
      case MnemonicProfile.bip39:
        throw ArgumentError(
          'Use MnemonicProfile.tonNative or bip39TonEd25519 for TON; '
          'standard BIP-39 alone does not define a TON seed.',
        );
    }
  }

  TonDerivedWallet _fromTonNative({
    required List<String> mnemonicWords,
    required String password,
    required DerivationProfile derivation,
    required int subWalletId,
    required bool bounceableAddress,
    required bool testnet,
  }) {
    final mnemonic = Mnemonic.fromString(mnemonicWords.join(' '));
    final seed = TonSeedGenerator(mnemonic)
        .generate(password: password, validateTonMnemonic: true);
    final privateKey = TonPrivateKey.fromBytes(seed);
    return _walletFromPrivateKey(
      privateKey: privateKey,
      derivation: derivation,
      mnemonicProfile: MnemonicProfile.tonNative,
      subWalletId: subWalletId,
      bounceableAddress: bounceableAddress,
      testnet: testnet,
    );
  }

  TonDerivedWallet _fromBip39Ed25519({
    required List<String> mnemonicWords,
    required String passphrase,
    required DerivationProfile derivation,
    required int subWalletId,
    required bool bounceableAddress,
    required bool testnet,
  }) {
    final mnemonic = Mnemonic.fromString(mnemonicWords.join(' '));
    final seed = Bip39SeedGenerator(mnemonic).generate(passphrase);
    final coin = testnet ? Bip44Coins.tonTestnet : Bip44Coins.tonMainnet;
    final bip = Bip44.fromSeed(seed, coin).deriveDefaultPath;
    final privateKey = TonPrivateKey.fromBytes(bip.privateKey.toBytes());
    return _walletFromPrivateKey(
      privateKey: privateKey,
      derivation: derivation,
      mnemonicProfile: MnemonicProfile.bip39TonEd25519,
      subWalletId: subWalletId,
      bounceableAddress: bounceableAddress,
      testnet: testnet,
    );
  }

  TonDerivedWallet _walletFromPrivateKey({
    required TonPrivateKey privateKey,
    required DerivationProfile derivation,
    required MnemonicProfile mnemonicProfile,
    required int subWalletId,
    required bool bounceableAddress,
    required bool testnet,
  }) {
    final publicKey = privateKey.toPublicKey();
    final chainId = testnet ? TonChainId.testnet : TonChainId.mainnet;
    final wallet = WalletV4.create(
      publicKey: publicKey.toBytes(),
      subWalletId: subWalletId == 0 ? null : subWalletId,
      bounceableAddress: bounceableAddress,
      chainId: chainId,
    );
    final friendly = wallet.address.toFriendly(testOnly: testnet);
    final account = WalletAccount(
      networkId: NetworkId.ton,
      address: friendly.toString(),
      derivationPath: derivation.resolvePath(),
      publicKeyHex: publicKey.toHex(),
      privateKeyHex: privateKey.toHex(),
    );
    return TonDerivedWallet(
      account: account,
      privateKey: privateKey,
      publicKey: publicKey,
      wallet: wallet,
      mnemonicProfile: mnemonicProfile,
    );
  }
}