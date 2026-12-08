import '../money/money.dart';

/// Immutable metadata for a tradable equity instrument.
class StockInfo {
  const StockInfo({
    required this.symbol,
    required this.companyName,
    required this.sector,
    required this.initialLtp,
    required this.prevClose,
  });

  final String symbol;
  final String companyName;
  final String sector;
  final Money initialLtp;
  final Money prevClose;
}

/// Canonical catalog of the 10 NSE stocks used throughout the app.
abstract final class StockCatalog {
  /// Standard NSE tick size: ₹0.05 = 5 paise.
  static const int tickSizePaise = 5;

  static final List<StockInfo> all = List<StockInfo>.unmodifiable([
    StockInfo(
      symbol: 'RELIANCE',
      companyName: 'Reliance Industries Ltd.',
      sector: 'Energy & Retail',
      initialLtp: Money.fromRupees(2945, 50),
      prevClose: Money.fromRupees(2918, 25),
    ),
    StockInfo(
      symbol: 'TCS',
      companyName: 'Tata Consultancy Services',
      sector: 'IT Services',
      initialLtp: Money.fromRupees(4120, 75),
      prevClose: Money.fromRupees(4142, 10),
    ),
    StockInfo(
      symbol: 'INFY',
      companyName: 'Infosys Ltd.',
      sector: 'IT Services',
      initialLtp: Money.fromRupees(1865, 25),
      prevClose: Money.fromRupees(1844, 80),
    ),
    StockInfo(
      symbol: 'HDFCBANK',
      companyName: 'HDFC Bank Ltd.',
      sector: 'Banking',
      initialLtp: Money.fromRupees(1742, 40),
      prevClose: Money.fromRupees(1736, 90),
    ),
    StockInfo(
      symbol: 'ICICIBANK',
      companyName: 'ICICI Bank Ltd.',
      sector: 'Banking',
      initialLtp: Money.fromRupees(1298, 60),
      prevClose: Money.fromRupees(1306, 45),
    ),
    StockInfo(
      symbol: 'SBIN',
      companyName: 'State Bank of India',
      sector: 'Banking',
      initialLtp: Money.fromRupees(842, 15),
      prevClose: Money.fromRupees(831, 50),
    ),
    StockInfo(
      symbol: 'ITC',
      companyName: 'ITC Ltd.',
      sector: 'FMCG',
      initialLtp: Money.fromRupees(486, 80),
      prevClose: Money.fromRupees(489, 15),
    ),
    StockInfo(
      symbol: 'LT',
      companyName: 'Larsen & Toubro Ltd.',
      sector: 'Infrastructure',
      initialLtp: Money.fromRupees(3654, 90),
      prevClose: Money.fromRupees(3619, 40),
    ),
    StockInfo(
      symbol: 'BHARTIARTL',
      companyName: 'Bharti Airtel Ltd.',
      sector: 'Telecom',
      initialLtp: Money.fromRupees(1628, 35),
      prevClose: Money.fromRupees(1612, 00),
    ),
    StockInfo(
      symbol: 'AXISBANK',
      companyName: 'Axis Bank Ltd.',
      sector: 'Banking',
      initialLtp: Money.fromRupees(1184, 70),
      prevClose: Money.fromRupees(1191, 25),
    ),
  ]);

  static final List<String> symbols = List<String>.unmodifiable(
    all.map((s) => s.symbol),
  );

  static final Map<String, StockInfo> _bySymbol = Map<String, StockInfo>.unmodifiable({
    for (final stock in all) stock.symbol: stock,
  });

  static StockInfo bySymbol(String symbol) {
    final info = _bySymbol[symbol];
    if (info == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    return info;
  }

  static bool containsSymbol(String symbol) => _bySymbol.containsKey(symbol);
}
