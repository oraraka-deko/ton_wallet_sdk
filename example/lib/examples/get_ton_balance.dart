import 'dart:io';

import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

/// Reads native TON balance for a restored wallet on testnet.
Future<void> main() async {
  // Replace with your test mnemonic (never use mainnet secrets in examples).
  const words = <String>[
    // ...
  ];
  if (words.isEmpty) {
    print('Add a testnet mnemonic to run this example.');
    return;
  }

  final client = createTonQuickClient(
    TonNetworkConfig.testnet(
      tonCenterApiKey: Platform.environment['TONCENTER_TESTNET_API_KEY'],
    ),
  );

  final wallet = await Wallet.restore(
    mnemonicWords: words,
    mnemonicProfile: MnemonicProfile.tonNative,
    testnetTon: true,
    tonConfig: TonWalletConfig.testnetV4,
  );

  final ton = wallet.ton(client);
  final nanoton = await ton.getBalance();
  print('Address: ${ton.address}');
  print('Balance: ${TonHelper.fromNanoGrams(nanoton)} TON');
}