import 'network_id.dart';

/// A single derived account on one network (address + optional secret handles).
class WalletAccount {
  const WalletAccount({
    required this.networkId,
    required this.address,
    required this.derivationPath,
    this.publicKeyHex,
    this.privateKeyHex,
  });

  final NetworkId networkId;
  final String address;
  final String derivationPath;

  /// Hex-encoded public key when derived from an HD profile.
  final String? publicKeyHex;

  /// Hex-encoded secp256k1 or Ed25519 secret; never log or persist outside
  /// secure storage.
  final String? privateKeyHex;
}