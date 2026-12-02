/// Normalized quote/search result shared by the LBank and BiQuote adapters.
class MarketAsset {
  const MarketAsset({
    required this.source, required this.symbol, required this.description,
    required this.marketType, this.exchange = '', this.price, this.changePercent,
    this.quoteTime, this.marketState = '',
  });
  final String source;
  final String symbol;
  final String description;
  final String marketType;
  final String exchange;
  final double? price;
  final double? changePercent;
  final DateTime? quoteTime;
  final String marketState;
}
