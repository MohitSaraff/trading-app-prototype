import '../core/money.dart';

class Stock {
  const Stock(this.symbol, this.name, this.openingPrice);

  final String symbol;
  final String name;

  /// Previous close; the mock feed starts each session from here.
  final Money openingPrice;
}

/// The tradable universe. The first ten are the stocks the brief requires;
/// the rest are extra NSE large caps. Trim this list to change the universe:
/// nothing else in the app hard-codes a symbol.
const List<Stock> kStocks = [
  Stock('RELIANCE', 'Reliance Industries', Money(294550)),
  Stock('TCS', 'Tata Consultancy Services', Money(389240)),
  Stock('INFY', 'Infosys', Money(156875)),
  Stock('HDFCBANK', 'HDFC Bank', Money(164230)),
  Stock('ICICIBANK', 'ICICI Bank', Money(112465)),
  Stock('SBIN', 'State Bank of India', Money(82510)),
  Stock('ITC', 'ITC Limited', Money(43685)),
  Stock('LT', 'Larsen & Toubro', Money(356790)),
  Stock('BHARTIARTL', 'Bharti Airtel', Money(142355)),
  Stock('AXISBANK', 'Axis Bank', Money(117840)),
  Stock('KOTAKBANK', 'Kotak Mahindra Bank', Money(178620)),
  Stock('HINDUNILVR', 'Hindustan Unilever', Money(245310)),
  Stock('BAJFINANCE', 'Bajaj Finance', Money(712445)),
  Stock('MARUTI', 'Maruti Suzuki India', Money(1248900)),
  Stock('SUNPHARMA', 'Sun Pharmaceutical', Money(168755)),
  Stock('TATAMOTORS', 'Tata Motors', Money(96420)),
  Stock('WIPRO', 'Wipro', Money(52865)),
  Stock('ASIANPAINT', 'Asian Paints', Money(289015)),
  Stock('TITAN', 'Titan Company', Money(342680)),
  Stock('NTPC', 'NTPC', Money(36290)),
];

final Map<String, Stock> kStocksBySymbol = {
  for (final stock in kStocks) stock.symbol: stock,
};
