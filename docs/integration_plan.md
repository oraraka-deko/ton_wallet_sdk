# Integration plan (Stage 2)

## Package identity

- **Name:** `ton_wallet_sdk` (workspace: `mallet/ton_wallet_sdk`)
- **Public entry:** `package:ton_wallet_sdk/ton_wallet_sdk.dart`
- **Legacy TON surface:** unchanged exports under `lib/src/{boc,contracts,provider,ton_connect}/`

## Dependency map (target)

| Concern | Source repo | Strategy |
|---------|-------------|----------|
| TON cells, wallets, jettons, NFTs, providers | `ton_dart` (in-tree) | Already merged |
| Ed25519, TON mnemonic, BIP-44 TON | `blockchain_utils` (pub) | Keep single dependency |
| BIP-39 secp256k1 addresses | `multi_chain_wallet` (in-tree) | **Done** — `lib/src/wallet/hd/` |
| EVM + BNB txs/RPC | `On_chain` | Copy `ethereum/` + `solidity/` subsets → `lib/src/chains/ethereum/` |
| TRON | `On_chain` | Copy `tron/` core keys, address, TRC-20 → `lib/src/chains/tron/` |
| BTC + DOGE UTXO | `coinlib` or `coin` | Copy tx build + sign + network params → `lib/src/chains/bitcoin/`, `dogecoin/` |
| EVM JSON-RPC (optional) | `web3dart` | Only if On_chain RPC ergonomics insufficient |
| Ton Connect protocol delta | `ton_connect_dart` | Diff against `lib/src/ton_connect`; merge missing bridge features |
| Wallet registry | `wallets-list` | Optional JSON asset or runtime fetch — no protocol code |

## Duplicates to eliminate

- Multiple BIP-39 implementations (`wallet`, `hd_wallet_kit`, `coin`) → standardize on **`blockchain_utils`** + integrated HD module.
- Multiple secp256k1 stacks (`pointycastle` in HD module vs `blockchain_utils` vs `coinlib` FFI) → prefer **`blockchain_utils`** for signing in new code; isolate `pointycastle` to ported HD file until refactor.
- TRON: do not combine `dart_tron` gRPC stubs with `On_chain` models in the same public API.

## Migration phases (execution order)

1. **Core wallet API** — `Wallet`, `MnemonicProfile`, `NetworkId`, `TonWallet` (**in progress**)
2. **TON hardening** — wallet version enum in facade, jetton/NFT high-level methods on `TonWallet`, Toncenter config types
3. **On_chain ETH/TRON import** — license headers, shrink exports, chain adapters implementing `BlockchainAdapter`
4. **UTXO chains** — coinlib/coin port + Electrum/blockbook provider interface
5. **Assets portfolio** — extend `Asset` with discovery/registry
6. **Security** — `SecureStorage` interface, backup encryption, redacted logging audit
7. **Docs/examples** — `example/*.dart` for multichain + TON flows

## Verification gates

- HD tests: `dart test test/wallet/` (no Rust backend required)
- TON tests: `BU_BACKEND=dart dart test` for packages without FFI
- Live Toncenter: `TON_LIVE_TEST=1` against testnet only