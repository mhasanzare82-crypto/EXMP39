import 'dart:convert';
import 'package:http/http.dart' as http;
import 'market_asset.dart';

abstract class MarketDataProvider {
  String get sourceName;
  Future<List<MarketAsset>> search(String query);
}

class BiQuoteProvider implements MarketDataProvider {
  BiQuoteProvider({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  @override
  String get sourceName => 'BiQuote';

  @override
  Future<List<MarketAsset>> search(String query) async {
    if (query.trim().isEmpty) return const [];
    final uri = Uri.https('biquote.io', '/api/symbols/search', {
      'q': query.trim(), 'limit': '30',
    });
    final response = await _client.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('BiQuote پاسخ ${response.statusCode} برگرداند.');
    }
    final decoded = jsonDecode(response.body);
    final rows = decoded is List ? decoded :
        (decoded is Map && decoded['items'] is List ? decoded['items'] as List : <dynamic>[]);
    final assets = rows.whereType<Map>().map((row) => MarketAsset(
      source: sourceName,
      symbol: (row['name'] ?? row['symbol'] ?? '').toString(),
      description: (row['description'] ?? '').toString(),
      marketType: (row['type'] ?? '').toString(),
      exchange: (row['exchange'] ?? row['source'] ?? '').toString(),
    )).where((a) => a.symbol.isNotEmpty).toList();
    return Future.wait(assets.take(20).map(_attachQuote));
  }

  Future<MarketAsset> _attachQuote(MarketAsset asset) async {
    try {
      final uri = Uri.https('biquote.io', '/api/${Uri.encodeComponent(asset.symbol)}');
      final response = await _client.get(uri).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return asset;
      final data = jsonDecode(response.body);
      if (data is! Map) return asset;
      return MarketAsset(
        source: asset.source, symbol: asset.symbol,
        description: asset.description, marketType: asset.marketType,
        exchange: asset.exchange,
        price: _number(data['mid'] ?? data['last'] ?? data['bid']),
        changePercent: _number(data['dayDiffPercent']),
        quoteTime: DateTime.tryParse((data['timestamp'] ?? '').toString()),
        marketState: (data['marketState'] ?? '').toString(),
      );
    } catch (_) { return asset; }
  }
}

class LBankProvider implements MarketDataProvider {
  LBankProvider({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  @override
  String get sourceName => 'LBank';

  @override
  Future<List<MarketAsset>> search(String query) async {
    if (query.trim().isEmpty) return const [];
    // Prefer V3. V2 fallback is temporary because LBank schedules its retirement
    // for January 2027.
    try {
      final timestampNs = DateTime.now().microsecondsSinceEpoch * 1000;
      final response = await _client.post(
        Uri.https('openapi.lbank.com', '/api/v3/market/tickers-full'),
        headers: {'Content-Type': 'application/json', 'ex-timestamp': timestampNs.toString()},
        body: jsonEncode({'category': 'spot'}),
      ).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final data = decoded is Map ? decoded['data'] : null;
        final rows = data is Map && data['list'] is List ? data['list'] as List :
            (data is List ? data : <dynamic>[]);
        final found = rows.whereType<Map>().map(_fromV3).where((a) =>
          '${a.symbol} ${a.description}'.toLowerCase().contains(query.trim().toLowerCase())
        ).take(30).toList();
        if (found.isNotEmpty) return found;
      }
    } catch (_) {
      // Fall back to the public V2 market endpoint while it remains available.
    }

    final uri = Uri.https('api.lbkex.com', '/v2/ticker/24hr.do', {'symbol': 'all'});
    final response = await _client.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('LBank پاسخ ${response.statusCode} برگرداند.');
    }
    final decoded = jsonDecode(response.body);
    final rows = decoded is Map && decoded['data'] is List ? decoded['data'] as List : <dynamic>[];
    final needle = query.trim().toLowerCase();
    return rows.whereType<Map>().map(_fromV2).where((a) =>
      '${a.symbol} ${a.description}'.toLowerCase().contains(needle)
    ).take(30).toList();
  }

  MarketAsset _fromV3(Map row) {
    final symbol = (row['s'] ?? row['symbol'] ?? '').toString();
    return MarketAsset(
      source: sourceName, symbol: symbol,
      description: symbol.replaceAll('_', ' / ').toUpperCase(),
      marketType: 'Spot',
      price: _number(row['c'] ?? row['last_price'] ?? row['lastPrice']),
      changePercent: _number(row['p'] ?? row['price24h_pcnt']),
    );
  }

  MarketAsset _fromV2(Map row) {
    final symbol = (row['symbol'] ?? '').toString();
    final ticker = row['ticker'] is Map ? row['ticker'] as Map : const {};
    return MarketAsset(
      source: sourceName, symbol: symbol,
      description: symbol.replaceAll('_', ' / ').toUpperCase(),
      marketType: 'Spot',
      price: _number(ticker['latest']),
      changePercent: _number(ticker['change']),
      quoteTime: _dateFromEpoch(row['timestamp']),
    );
  }
}

double? _number(dynamic value) => value == null ? null : double.tryParse(value.toString());

DateTime? _dateFromEpoch(dynamic value) {
  final milliseconds = int.tryParse(value?.toString() ?? '');
  return milliseconds == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
}
