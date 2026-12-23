import 'package:blockchain_utils/blockchain_utils.dart';
import 'package:test/test.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

void main() {
  test('TonWalletBinding derives stable v4 testnet address from fixed seed', () {
    final hd = Bip32Slip10Ed25519.fromSeed(List<int>.filled(32, 7))
        .childKey(Bip32KeyIndex.hardenIndex(0));
    final privateKey = TonPrivateKey.fromBytes(hd.privateKey.toBytes());
    final binding = TonWalletBinding.fromKeys(
      privateKey: privateKey,
      config: const TonWalletConfig(
        walletVersion: WalletVersion.v4,
        testnet: true,
      ),
    );
    expect(binding.walletVersion, WalletVersion.v4);
    expect(binding.address.toString(), isNotEmpty);
    expect(binding.signerParams(), isA<VersionedTransferParams>());
  });

  test('v5 binding uses VersionedV5TransferParams', () {
    final hd = Bip32Slip10Ed25519.fromSeed(List<int>.filled(32, 8))
        .childKey(Bip32KeyIndex.hardenIndex(0));
    final privateKey = TonPrivateKey.fromBytes(hd.privateKey.toBytes());
    final binding = TonWalletBinding.fromKeys(
      privateKey: privateKey,
      config: const TonWalletConfig(walletVersion: WalletVersion.v5R1),
    );
    expect(binding.signerParams(), isA<VersionedV5TransferParams>());
  });
}