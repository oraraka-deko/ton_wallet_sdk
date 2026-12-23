import 'package:blockchain_utils/blockchain_utils.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import 'network_id.dart';
import 'ton_wallet_binding.dart';
import 'ton_wallet_config.dart';
import 'wallet_account.dart';
import 'mnemonic_profile.dart';
import 'derivation_profile.dart';

/// TON key material and wallet contract handle for one sub-wallet.
class TonDerivedWallet {
  TonDerivedWallet({
    required this.account,
    required this.binding,
    required this.mnemonicProfile,
  });

  final WalletAccount account;
  final TonWalletBinding binding;
  final MnemonicProfile mnemonicProfile;

  TonPrivateKey get privateKey => binding.privateKey;
  TonPublicKey get publicKey => binding.publicKey;
  TonAddress get address => binding.address;
  VersionedWalletContract get contract => binding.contract;
}

/// Derives TON keys for the supported mnemonic profiles.
class TonDerivationService {
  const TonDerivationService();

  TonDerivedWallet fromMnemonic({
    required List<String> mnemonicWords,
    required MnemonicProfile profile,
    TonWalletConfig config = TonWalletConfig.mainnetV4,
    String password = '',
    String passphrase = '',
    DerivationProfile derivation = const DerivationProfile(
      networkId: NetworkId.ton,
      pathTemplate: "m/44'/607'/0'",
    ),
  }) {
    final effectiveConfig = config.copyWith(testnet: config.testnet);
    switch (profile) {
      case MnemonicProfile.tonNative:
        return _fromTonNative(
          mnemonicWords: mnemonicWords,
          password: password,
          derivation: derivation,
          config: effectiveConfig,
        );
      case MnemonicProfile.bip39TonEd25519:
        return _fromBip39Ed25519(
          mnemonicWords: mnemonicWords,
          passphrase: passphrase,
          derivation: derivation,
          config: effectiveConfig,
        );
      case MnemonicProfile.bip39:
        throw ArgumentError(
          'Use MnemonicProfile.tonNative or bip39TonEd25519 for TON.',
        );
    }
  }

  TonDerivedWallet _fromTonNative({
    required List<String> mnemonicWords,
    required String password,
    required DerivationProfile derivation,
    required TonWalletConfig config,
  }) {
    final mnemonic = Mnemonic.fromString(mnemonicWords.join(' '));
    final seed = TonSeedGenerator(mnemonic)
        .generate(password: password, validateTonMnemonic: true);
    final privateKey = TonPrivateKey.fromBytes(seed);
    return _finish(
      privateKey: privateKey,
      derivation: derivation,
      config: config,
      mnemonicProfile: MnemonicProfile.tonNative,
    );
  }

  TonDerivedWallet _fromBip39Ed25519({
    required List<String> mnemonicWords,
    required String passphrase,
    required DerivationProfile derivation,
    required TonWalletConfig config,
  }) {
    final mnemonic = Mnemonic.fromString(mnemonicWords.join(' '));
    final seed = Bip39SeedGenerator(mnemonic).generate(passphrase);
    final coin =
        config.testnet ? Bip44Coins.tonTestnet : Bip44Coins.tonMainnet;
    final bip = Bip44.fromSeed(seed, coin).deriveDefaultPath;
    final privateKey = TonPrivateKey.fromBytes(bip.privateKey.toBytes());
    return _finish(
      privateKey: privateKey,
      derivation: derivation,
      config: config,
      mnemonicProfile: MnemonicProfile.bip39TonEd25519,
    );
  }

  TonDerivedWallet _finish({
    required TonPrivateKey privateKey,
    required DerivationProfile derivation,
    required TonWalletConfig config,
    required MnemonicProfile mnemonicProfile,
  }) {
    final binding = TonWalletBinding.fromKeys(
      privateKey: privateKey,
      config: config,
    );
    final friendly =
        binding.address.toFriendly(testOnly: config.testnet);
    final account = WalletAccount(
      networkId: NetworkId.ton,
      address: friendly.toString(),
      derivationPath: derivation.resolvePath(),
      publicKeyHex: binding.publicKey.toHex(),
      privateKeyHex: binding.privateKey.toHex(),
    );
    return TonDerivedWallet(
      account: account,
      binding: binding,
      mnemonicProfile: mnemonicProfile,
    );
  }
}