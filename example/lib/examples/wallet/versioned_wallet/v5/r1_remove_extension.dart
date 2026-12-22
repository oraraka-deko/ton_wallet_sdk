import 'package:example/examples/wallet/test_wallet.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

void main() async {
  final TestWallet<WalletV5R1> wallet = TestWallet(version: WalletVersion.v5R1);
  final TestWallet<WalletV5R1> newExtension =
      TestWallet(version: WalletVersion.v5R1, index: 12);
  await wallet.wallet.sendTransfer(
      params: VersionedV5TransferParams.external(
          signer: wallet.signer,
          messages: [OutActionRemoveExtension(newExtension.address)]),
      client: wallet.client);
}
