import 'package:blockchain_utils/blockchain_utils.dart';
import 'package:ton_wallet_sdk/src/provider/api/client/client.dart';

import 'ton_wallet_config.dart';
import 'hd/chains/supported_chain.dart';
import 'hd/mnemonic_wallet.dart';
import 'mnemonic_profile.dart';
import 'network_id.dart';
import 'ton_derivation.dart';
import 'ton_wallet.dart';
import 'wallet_account.dart';

/// Unified multichain wallet rooted in explicit mnemonic profiles.
class Wallet {
  Wallet._({
    required this.mnemonicProfile,
    required this.mnemonicWords,
    this.bip39Passphrase = '',
    this.tonPassword = '',
    this.tonDerived,
  });

  final MnemonicProfile mnemonicProfile;
  final List<String> mnemonicWords;
  final String bip39Passphrase;
  final String tonPassword;
  final TonDerivedWallet? tonDerived;

  /// Creates a new wallet with fresh entropy.
  static Future<Wallet> create({
    MnemonicProfile mnemonicProfile = MnemonicProfile.bip39,
    int wordCount = 12,
    String bip39Passphrase = '',
    String tonPassword = '',
    bool testnetTon = false,
    TonWalletConfig tonConfig = TonWalletConfig.mainnetV4,
  }) async {
    final words = switch (mnemonicProfile) {
      MnemonicProfile.bip39 || MnemonicProfile.bip39TonEd25519 => () {
          final count = wordCount == 24
              ? Bip39WordsNum.wordsNum24
              : Bip39WordsNum.wordsNum12;
          final mnemonic =
              Bip39MnemonicGenerator(Bip39Languages.english).fromWordsNumber(
            count,
          );
          return mnemonic.toList();
        }(),
      MnemonicProfile.tonNative => () {
          final mnemonic = TonMnemonicGenerator().fromWordsNumber(
            wordCount == 24 ? 24 : 12,
            password: tonPassword,
          );
          return mnemonic.toList();
        }(),
    };

    return restore(
      mnemonicWords: words,
      mnemonicProfile: mnemonicProfile,
      bip39Passphrase: bip39Passphrase,
      tonPassword: tonPassword,
      testnetTon: testnetTon,
      tonConfig: tonConfig.copyWith(testnet: testnetTon),
    );
  }

  /// Restores accounts from an existing recovery phrase.
  static Future<Wallet> restore({
    required List<String> mnemonicWords,
    required MnemonicProfile mnemonicProfile,
    String bip39Passphrase = '',
    String tonPassword = '',
    bool testnetTon = false,
    TonWalletConfig tonConfig = TonWalletConfig.mainnetV4,
  }) async {
    TonDerivedWallet? ton;
    if (mnemonicProfile == MnemonicProfile.tonNative ||
        mnemonicProfile == MnemonicProfile.bip39TonEd25519) {
      ton = const TonDerivationService().fromMnemonic(
        mnemonicWords: mnemonicWords,
        profile: mnemonicProfile,
        password: tonPassword,
        passphrase: bip39Passphrase,
        config: tonConfig.copyWith(testnet: testnetTon),
      );
    } else {
      MnemonicWallet.validateMnemonic(mnemonicWords.join(' '));
    }

    return Wallet._(
      mnemonicProfile: mnemonicProfile,
      mnemonicWords: List.unmodifiable(mnemonicWords),
      bip39Passphrase: bip39Passphrase,
      tonPassword: tonPassword,
      tonDerived: ton,
    );
  }

  /// Derives a [WalletAccount] for the requested network.
  ///
  /// [accountIndex] currently maps to the last component of the default BIP
  /// path templates (e.g. `…/0/{index}`); non-zero indexes will gain full path
  /// construction in a follow-up change.
  Future<WalletAccount> account(
    NetworkId network, {
    int accountIndex = 0,
  }) async {
    if (network == NetworkId.ton) {
      if (tonDerived == null) {
        throw StateError(
          'TON account requires MnemonicProfile.tonNative or bip39TonEd25519.',
        );
      }
      return tonDerived!.account;
    }

    if (mnemonicProfile != MnemonicProfile.bip39 &&
        mnemonicProfile != MnemonicProfile.bip39TonEd25519) {
      throw StateError('Non-TON chains require MnemonicProfile.bip39 family.');
    }

    if (accountIndex != 0) {
      throw UnimplementedError(
        'accountIndex $accountIndex — customize DerivationProfile next.',
      );
    }

    final chain = _mapNetworkToSupportedChain(network);
    final derived = await MnemonicWallet.derive(
      mnemonic: mnemonicWords.join(' '),
      passphrase: bip39Passphrase,
      chain: chain,
    );

    return WalletAccount(
      networkId: network,
      address: derived.address,
      derivationPath: derived.path,
      publicKeyHex: derived.publicKeyHex,
      privateKeyHex: derived.privateKeyHex,
    );
  }

  /// TON-specific facade; supply a configured [TonQuickClient] for RPC calls.
  TonWallet ton(TonQuickClient client) {
    if (tonDerived == null) {
      throw StateError(
        'TON facade requires tonNative or bip39TonEd25519 profile.',
      );
    }
    return TonWallet(derived: tonDerived!, client: client);
  }

  static SupportedChain _mapNetworkToSupportedChain(NetworkId id) {
    return switch (id) {
      NetworkId.bitcoin => SupportedChain.bitcoinSegwit,
      NetworkId.dogecoin => SupportedChain.dogecoin,
      NetworkId.ethereum => SupportedChain.eth,
      NetworkId.bnbSmartChain => SupportedChain.bnb,
      NetworkId.tron => SupportedChain.tron,
      NetworkId.ton => throw ArgumentError('Use wallet.ton for TON'),
    };
  }
}