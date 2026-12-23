// Live integration: TonWallet jetton/NFT discovery + on-chain jetton checks.
//
// Uses testnet fixtures with known indexed assets (see live_test_support.dart).
//
// Run:
//   TON_LIVE_TEST=1 dart test test/live/live_ton_wallet_jetton_nft_test.dart
//
// Optional: TONCENTER_TESTNET_API_KEY=... (higher Toncenter rate limits)
//
// Note: markTestSkipped does not stop the test body — always `return` after it.
// ignore_for_file: avoid_print

import 'dart:io';

import 'package:blockchain_utils/blockchain_utils.dart';
import 'package:test/test.dart';
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

import 'live_test_support.dart';

void main() {
  blockchainUtils.setDartApi();
  final live = Platform.environment['TON_LIVE_TEST'] == '1';

  group(
    'live TonWallet jettons & NFTs (testnet)',
    skip: live ? false : 'Set TON_LIVE_TEST=1',
    () {
      late LiveQuickClients clients;
      late TonWallet watchWallet;

      setUpAll(() {
        final net = LiveNetConfig.testnetOnly;
        clients = createLiveClients(net);
        watchWallet = TonWallet.watch(
          ownerAddress: liveTestnetAssetOwnerRaw,
          client: clients.tonApi,
          testnet: true,
        );
      });

      tearDownAll(() => clients.close());

      test('TonWallet.watch getJettons returns indexed balances', () async {
        final jettons = await watchWallet.getJettons(limit: 10);
        print('jettons: ${jettons.length}');
        expect(jettons, isNotEmpty);
        final tst = jettons.where(
          (j) =>
              _normAddr(j.minter) == _normAddr(liveTestnetJettonMasterTst),
        );
        expect(tst.isNotEmpty, isTrue, reason: 'TST jetton expected in fixture');
        expect(tst.first.balance > BigInt.zero, isTrue);
        final asset = watchWallet.jettonAsAsset(tst.first);
        expect(asset.type, AssetType.jetton);
        expect(asset.networkId, 'ton-testnet');
      });

      test('TonWallet.watch getNFTs returns items for owner', () async {
        final nfts = await watchWallet.getNFTs(limit: 5);
        print('nfts: ${nfts.length}');
        expect(nfts, isNotEmpty);
        final known = nfts.where(
          (n) =>
              n.itemAddress.toLowerCase() ==
              liveTestnetNftItem.toLowerCase(),
        );
        expect(known, isNotEmpty);
        expect(known.first.ownerAddress, isNotNull);
      });

      test('jetton wallet address matches on-chain get_wallet_address', () async {
        final jettons = await watchWallet.getJettons(limit: 5);
        expect(jettons, isNotEmpty);
        final row = jettons.firstWhere(
          (j) =>
              _normAddr(j.minter) == _normAddr(liveTestnetJettonMasterTst),
          orElse: () => jettons.first,
        );
        final owner = TonAddress(liveTestnetAssetOwnerRaw);
        final master = TonAddress(liveTestnetJettonMasterTst);
        final onChain = await clients.tonApi.getJettonWalletAddress(
          owner: owner,
          jettonMaster: master,
        );
        expect(
          _normAddr(row.wallet),
          _normAddr(onChain.toString()),
          reason: 'indexer jetton wallet should match chain get-method',
        );
        final balance = await clients.tonApi.getJettonBalance(
          jettonWallet: onChain,
        );
        expect(balance > BigInt.zero, isTrue);
        if (balance != row.balance) {
          print(
            'note: indexer balance $balance != API row ${row.balance} (eventual consistency)',
          );
        }
      });

      test('getAccountNfts via Toncenter v3 indexer', () async {
        final nfts = await clients.tonCenterOnly.getAccountNfts(
          owner: liveTestnetAssetOwnerRaw,
          limit: 3,
        );
        print('toncenter nfts: ${nfts.length}');
        expect(nfts, isNotEmpty);
        expect(nfts.first.itemAddress, isNotEmpty);
      });

      test('getAccountTransactions returns history rows', () async {
        final txs = await watchWallet.getTransactions(limit: 5);
        print('txs: ${txs.length}');
        expect(txs, isNotEmpty);
        expect(txs.first.hash, isNotNull);
      });

      test('getAccountJettons via Toncenter v3 indexer', () async {
        final jettons = await clients.tonCenterOnly.getAccountJettons(
          owner: liveTestnetAssetOwnerRaw,
          limit: 5,
        );
        print('toncenter jettons: ${jettons.length}');
        expect(jettons, isNotEmpty);
        final tst = jettons.where(
          (j) =>
              _normAddr(j.minter) == _normAddr(liveTestnetJettonMasterTst),
        );
        expect(tst, isNotEmpty);
      });

      test('transferJetton builds serialized BOC without broadcast', () async {
        final binding = liveExampleSigningBinding();
        final signing = TonWallet.fromBinding(
          binding: binding,
          client: clients.tonApi,
        );
        final jettonWallet = await clients.tonApi.getJettonWalletAddress(
          owner: binding.address,
          jettonMaster: TonAddress(liveTestnetJettonMasterTst),
        );
        final jettonWalletState =
            await clients.tonApi.getAccountState(jettonWallet);
        if (!jettonWalletState.state.isActive) {
          markTestSkipped(
            'Signing wallet has no active TST jetton wallet '
            '(state=${jettonWalletState.state.value}).',
          );
          return;
        }
        final boc = await signing.transferJetton(
          jettonMasterAddress: liveTestnetJettonMasterTst,
          recipientAddress: liveTestnetAssetOwnerRaw,
          jettonAmount: BigInt.one,
          action: TonTransactionAction.boc,
        );
        expect(boc, isNotEmpty);
        expect(() => Cell.fromBase64(boc), returnsNormally);
      });

      test('transferNFT builds serialized BOC without broadcast', () async {
        final signing = TonWallet.fromBinding(
          binding: liveExampleSigningBinding(),
          client: clients.tonApi,
        );
        final boc = await signing.transferNFT(
          nftItemAddress: liveTestnetNftItem,
          newOwnerAddress: liveTestnetAssetOwnerRaw,
          action: TonTransactionAction.boc,
        );
        expect(boc, isNotEmpty);
        expect(() => Cell.fromBase64(boc), returnsNormally);
      });
    },
  );
}

String _normAddr(String a) {
  return TonAddress(a).toRawAddress().toLowerCase();
}