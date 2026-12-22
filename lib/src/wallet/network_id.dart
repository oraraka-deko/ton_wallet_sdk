/// Initial multichain networks supported by the unified wallet layer.
enum NetworkId {
  bitcoin,
  dogecoin,
  ethereum,
  bnbSmartChain,
  tron,
  ton,
}

extension NetworkIdX on NetworkId {
  String get id => switch (this) {
        NetworkId.bitcoin => 'bitcoin',
        NetworkId.dogecoin => 'dogecoin',
        NetworkId.ethereum => 'ethereum',
        NetworkId.bnbSmartChain => 'bnb-smart-chain',
        NetworkId.tron => 'tron',
        NetworkId.ton => 'ton',
      };

  /// Whether native coin amounts use EVM-style accounts (shared key with ETH).
  bool get sharesEvmAccountKey =>
      this == NetworkId.ethereum || this == NetworkId.bnbSmartChain;
}