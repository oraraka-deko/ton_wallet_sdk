import 'network_id.dart';

/// BIP derivation conventions exposed to application code.
class DerivationProfile {
  const DerivationProfile({
    required this.networkId,
    required this.pathTemplate,
    this.accountIndex = 0,
    this.addressIndex = 0,
  });

  final NetworkId networkId;

  /// Path with `{account}` and `{index}` placeholders for non-hardened tail
  /// segments, or a fixed path for hardened-only chains.
  final String pathTemplate;
  final int accountIndex;
  final int addressIndex;

  /// Default profiles aligned with common wallet conventions (verify against
  /// your compatibility target before mainnet use).
  static DerivationProfile defaults(NetworkId network, {int index = 0}) {
    return switch (network) {
      NetworkId.bitcoin => DerivationProfile(
          networkId: network,
          pathTemplate: "m/84'/0'/0'/0/{index}",
          addressIndex: index,
        ),
      NetworkId.dogecoin => DerivationProfile(
          networkId: network,
          pathTemplate: "m/44'/3'/0'/0/{index}",
          addressIndex: index,
        ),
      NetworkId.ethereum ||
      NetworkId.bnbSmartChain =>
        DerivationProfile(
          networkId: network,
          pathTemplate: "m/44'/60'/0'/0/{index}",
          addressIndex: index,
        ),
      NetworkId.tron => DerivationProfile(
          networkId: network,
          pathTemplate: "m/44'/195'/0'/0/{index}",
          addressIndex: index,
        ),
      NetworkId.ton => DerivationProfile(
          networkId: network,
          pathTemplate: "m/44'/607'/0'",
          accountIndex: index,
        ),
    };
  }

  String resolvePath() {
    return pathTemplate
        .replaceAll('{account}', "$accountIndex")
        .replaceAll('{index}', "$addressIndex");
  }
}