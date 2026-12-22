/// Unified fungible / native asset identity (not keyed by symbol alone).
enum AssetType {
  native,
  fungibleToken,
  jetton,
  nft,
}

class Asset {
  const Asset({
    required this.id,
    required this.networkId,
    required this.symbol,
    required this.name,
    required this.decimals,
    required this.type,
    this.contractAddress,
    this.imageUrl,
    this.verifiedMetadata = false,
  });

  final String id;
  final String networkId;
  final String symbol;
  final String name;
  final int decimals;
  final AssetType type;
  final String? contractAddress;
  final String? imageUrl;

  /// Whether metadata was validated against a trusted registry or on-chain
  /// standard layout (as opposed to indexer-supplied unverified data).
  final bool verifiedMetadata;
}