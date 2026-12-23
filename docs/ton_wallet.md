# TON wallet facade (`TonWallet`)

Stage 4 exposes a high-level TON API on top of the existing `ton_dart` engine (cells, contracts, providers).

## Components

| Piece | Role |
|-------|------|
| `TonWalletConfig` | Wallet revision (V3R2 / V4 / V5R1), testnet, bounceable addresses |
| `TonWalletBinding` | Keys + versioned wallet contract + `sendTon` |
| `TonNetworkConfig` | Toncenter / TonAPI base URLs and optional API key |
| `createTonQuickClient` | Builds `DefaultTonQuickClient` without embedded secrets |
| `TonWallet` | Balances, history, jettons, NFTs, transfers |

## Quick start

```dart
import 'package:ton_wallet_sdk/ton_wallet_sdk.dart';

Future<void> main() async {
  final network = TonNetworkConfig.testnet(tonCenterApiKey: Platform.environment['TONCENTER_KEY']);
  final client = createTonQuickClient(network);

  final wallet = await Wallet.restore(
    mnemonicWords: myWords,
    mnemonicProfile: MnemonicProfile.tonNative,
    testnetTon: true,
    tonConfig: const TonWalletConfig(
      walletVersion: WalletVersion.v4,
      testnet: true,
    ),
  );

  final ton = wallet.ton(client);
  final balance = await ton.getBalance();
  final jettons = await ton.getJettons();
  final nfts = await ton.getNFTs();
}
```

## Mnemonic profiles

- **`tonNative`** — TON word list + `TonSeedGenerator` (Tonkeeper-style seed).
- **`bip39TonEd25519`** — BIP-39 seed + `Bip44Coins.tonMainnet` default path.

Do not mix profiles silently. Inter-wallet compatibility must be verified per profile and wallet version.

## Supported wallet versions (binding)

- `WalletVersion.v3R2`
- `WalletVersion.v4` (default)
- `WalletVersion.v5R1`

Highload and legacy v1/v2 are available via low-level contracts but not yet on `TonWalletBinding`.

## Provider methods added in Stage 4

On `TonQuickClient` / `TonQuickClientApi`:

- `getAccountNfts` — Toncenter v3 + TonAPI
- `getAccountTransactions` — paginated history

Existing jetton listing uses `getAccountJettons` (Stage 3 engine).

## Security

- Pass Toncenter API keys via `TonNetworkConfig` or your own `TonServiceProvider`.
- Private keys remain in `TonPrivateKey` / binding; they are not sent to RPC.

## Not yet in the facade

- Fee estimation wrapper (use `estimateFee` on `TonQuickClientApi`)
- Wallet deploy helper
- TON Connect session management (see `lib/src/ton_connect/`)