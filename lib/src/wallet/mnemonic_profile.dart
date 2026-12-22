/// How recovery phrase entropy and seed generation are performed.
///
/// TON-native mnemonics and BIP-39 are not interchangeable; always pick an
/// explicit profile when creating or restoring a wallet.
enum MnemonicProfile {
  /// Standard BIP-39 (12/24 words) for secp256k1 chains in this SDK.
  bip39,

  /// TON word list + PBKDF2 seed (Tonkeeper-compatible scheme via
  /// [TonMnemonicGenerator] / [TonSeedGenerator] in `blockchain_utils`).
  tonNative,

  /// BIP-39 seed with SLIP-0010 / BIP-44 Ed25519 path for TON (`m/44'/607'/…`)
  /// via `blockchain_utils` [Bip44Coins.tonMainnet].
  ///
  /// Wallet contract version and sub-wallet index must still be chosen
  /// explicitly; this profile does not imply a particular wallet revision.
  bip39TonEd25519,
}