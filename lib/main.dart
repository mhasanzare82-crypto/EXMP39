import 'package:flutter/material.dart';
import 'data/market_asset.dart';
import 'data/market_data_provider.dart';

void main() => runApp(const MarketDeskApp());

class MarketDeskApp extends StatelessWidget {
  const MarketDeskApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Market Desk',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF10151D),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF36B7A5), brightness: Brightness.dark),
      useMaterial3: true,
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: const Color(0xFF1A222E),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    ),
    home: const MarketHomePage(),
  );
}

enum MarketSource { lbank, biquote }

class MarketHomePage extends StatefulWidget {
  const MarketHomePage({super.key});
  @override
  State<MarketHomePage> createState() => _MarketHomePageState();
}

class _MarketHomePageState extends State<MarketHomePage> {
  final _searchController = TextEditingController();
  final _lbank = LBankProvider();
  final _biquote = BiQuoteProvider();
  MarketSource _source = MarketSource.biquote;
  List<MarketAsset> _results = const [];
  MarketAsset? _selected;
  bool _loading = false;
  String? _error;

  Future<void> _search([String? value]) async {
    final query = (value ?? _searchController.text).trim();
    if (query.isEmpty) {
      setState(() { _results = const []; _selected = null; _error = null; });
      return;
    }
    setState(() { _loading = true; _error = null; _selected = null; });
    try {
      final provider = _source == MarketSource.lbank ? _lbank : _biquote;
      final results = await provider.search(query);
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
        if (results.isEmpty) _error = 'دارایی‌ای با این عبارت در این منبع پیدا نشد.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false; _results = const [];
        _error = 'دریافت اطلاعات ناموفق بود. اتصال اینترنت یا دسترسی منبع را بررسی کن.\n$error';
      });
    }
  }

  @override
  void dispose() { _searchController.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('مرکز بازارها'),
        actions: [Padding(
          padding: const EdgeInsetsDirectional.only(end: 18),
          child: Icon(Icons.show_chart, color: Theme.of(context).colorScheme.primary),
        )],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1050),
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              const Text('جست‌وجو و انتخاب دارایی', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('منبع قیمت را انتخاب کن، نام یا نماد دارایی را بنویس و نتیجه‌ها را بررسی کن.',
                style: TextStyle(color: Colors.white.withValues(alpha: .68))),
              const SizedBox(height: 22),
              SegmentedButton<MarketSource>(
                segments: const [
                  ButtonSegment(value: MarketSource.biquote, label: Text('BiQuote'), icon: Icon(Icons.public)),
                  ButtonSegment(value: MarketSource.lbank, label: Text('LBank'), icon: Icon(Icons.currency_bitcoin)),
                ],
                selected: {_source},
                onSelectionChanged: (selection) {
                  setState(() { _source = selection.first; _results = const []; _selected = null; _error = null; });
                  if (_searchController.text.trim().isNotEmpty) _search();
                },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _searchController,
                textDirection: TextDirection.ltr,
                textInputAction: TextInputAction.search,
                onSubmitted: _search,
                decoration: InputDecoration(
                  hintText: _source == MarketSource.lbank ? 'مثلاً BTC_USDT یا ETH_USDT' : 'مثلاً XAUUSD، EURUSD یا BTCUSD',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'پاک کردن',
                    onPressed: () { _searchController.clear(); _search(); },
                    icon: const Icon(Icons.close),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Align(alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(onPressed: _loading ? null : _search,
                  icon: const Icon(Icons.search), label: const Text('جست‌وجوی دارایی'))),
              const SizedBox(height: 24),
              if (_loading) const Padding(
                padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator())),
              if (_error != null) _MessagePanel(message: _error!),
              if (_results.isNotEmpty) ...[
                Row(children: [
                  const Text('نتایج جست‌وجو', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Text('${_results.length} مورد', style: const TextStyle(color: Colors.white60)),
                ]),
                const SizedBox(height: 10),
                ..._results.map(_assetTile),
              ],
              if (_selected != null) ...[const SizedBox(height: 20), _selectedPanel(_selected!)],
              const SizedBox(height: 28),
              const Divider(color: Color(0xFF303A48)),
              const SizedBox(height: 12),
              Text(_source == MarketSource.lbank
                ? 'LBank: جست‌وجو در جفت‌ارزهای بازار اسپات انجام می‌شود.'
                : 'BiQuote: جست‌وجو در نمادهای فارکس، فلزات، رمزارز، سهام و شاخص‌ها انجام می‌شود.',
                style: const TextStyle(color: Colors.white54, fontSize: 12)),
              const SizedBox(height: 6),
              const Text('این نسخه برای پیدا کردن و انتخاب نمادها و مشاهده قیمت در دسترس است؛ هنوز تاریخچه، نمودار و ذخیره‌سازی به آن اضافه نشده است.',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _assetTile(MarketAsset asset) => Card(
    color: const Color(0xFF1A222E), margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      onTap: () => setState(() => _selected = asset),
      title: Text(asset.symbol, textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text([asset.description, asset.marketType, asset.exchange].where((v) => v.isNotEmpty).join(' • '),
        maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(asset.price == null ? 'قیمت در دسترس نیست' : _formatPrice(asset.price!),
            style: const TextStyle(fontWeight: FontWeight.w700)),
          if (asset.changePercent != null) Text(
            '${asset.changePercent! >= 0 ? '+' : ''}${asset.changePercent!.toStringAsFixed(2)}%',
            style: TextStyle(fontSize: 12, color: asset.changePercent! >= 0 ? const Color(0xFF36C99A) : const Color(0xFFFF7373))),
        ],
      ),
    ),
  );

  Widget _selectedPanel(MarketAsset asset) => Card(
    color: const Color(0xFF202C39),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('دارایی انتخاب‌شده', style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 8),
        Text(asset.symbol, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(asset.description),
        const SizedBox(height: 14),
        const Text('آخرین قیمت دریافت‌شده'),
        const SizedBox(height: 4),
        Text(asset.price == null ? 'برای این نماد هنوز قیمتی دریافت نشده است.' : _formatPrice(asset.price!),
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        if (asset.marketState.isNotEmpty) Text('وضعیت بازار: ${asset.marketState}', style: const TextStyle(color: Colors.white60)),
        if (asset.quoteTime != null) Text('زمان داده: ${asset.quoteTime!.toLocal()}',
          style: const TextStyle(color: Colors.white60, fontSize: 12)),
      ]),
    ),
  );

  String _formatPrice(double value) => value.toStringAsFixed(value.abs() >= 100 ? 2 : 6);
}

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: const Color(0xFF1A222E), borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFF75434A))),
    child: Text(message, style: const TextStyle(color: Color(0xFFFFAAAA))),
  );
}
