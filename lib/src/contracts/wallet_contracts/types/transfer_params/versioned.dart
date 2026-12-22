import 'package:ton_wallet_sdk/src/contracts/core/core.dart';
import 'package:ton_wallet_sdk/src/crypto/crypto.dart';
import 'package:ton_wallet_sdk/src/models/models/out_action.dart';

class VersionedTransferParams
    extends WalletContractTransferParams<OutActionSendMsg> {
  final TonPrivateKey privateKey;
  VersionedTransferParams({
    super.messages = const [],
    required this.privateKey,
  });
}
