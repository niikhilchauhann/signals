import 'uni_stock_model.dart';

class PriceShockerResponse {
  final List<PriceShockerStock> stocks;

  PriceShockerResponse({required this.stocks});

  factory PriceShockerResponse.fromJson(Map<String, dynamic> json) {
    return PriceShockerResponse(
      stocks: (json['BSE_PriceShocker'] as List)
          .map((e) => PriceShockerStock.fromJson(e))
          .toList(),
    );
  }
}

class PriceShockerStock {
  final String tickerId;
  final String ric;
  final String nseCode;
  final String price;
  final String percentChange;
  final String netChange;
  final String bid;
  final String ask;
  final String high;
  final String low;
  final String open;
  final String lowCircuitLimit;
  final String upCircuitLimit;
  final String volume;
  final String displayName;
  final String? date;
  final String? time;
  final String? priceArrow;
  final String close;
  final String bidSize;
  final String askSize;
  final String averagePrice;
  final String? averageVolume;
  final String exchangeType;
  final String lotSize;
  final String deviation;
  final String actualDeviation;
  final String noOfDaysForAverage;
  final String? yearHighDate;
  final String? yearLowDate;
  final String tick;
  final String totalShareOutstanding;
  final String marketCap;
  final String shortTermTrends;
  final String longTermTrends;
  final String? sma;
  final String overallRating;
  final String description;
  final String isin;
  final String? ylow;
  final String? yhigh;

  PriceShockerStock({
    required this.tickerId,
    required this.ric,
    required this.nseCode,
    required this.price,
    required this.percentChange,
    required this.netChange,
    required this.bid,
    required this.ask,
    required this.high,
    required this.low,
    required this.open,
    required this.lowCircuitLimit,
    required this.upCircuitLimit,
    required this.volume,
    required this.displayName,
    this.date,
    this.time,
    this.priceArrow,
    required this.close,
    required this.bidSize,
    required this.askSize,
    required this.averagePrice,
    this.averageVolume,
    required this.exchangeType,
    required this.lotSize,
    required this.deviation,
    required this.actualDeviation,
    required this.noOfDaysForAverage,
    this.yearHighDate,
    this.yearLowDate,
    required this.tick,
    required this.totalShareOutstanding,
    required this.marketCap,
    required this.shortTermTrends,
    required this.longTermTrends,
    this.sma,
    required this.overallRating,
    required this.description,
    required this.isin,
    this.ylow,
    this.yhigh,
  });

  factory PriceShockerStock.fromJson(Map<String, dynamic> json) {
    return PriceShockerStock(
      tickerId: _str(json['tickerId']),
      ric: _str(json['ric']),
      nseCode: _str(json['nseCode']),
      price: _str(json['price']),
      percentChange: _str(json['percentChange']),
      netChange: _str(json['netChange']),
      bid: _str(json['bid']),
      ask: _str(json['ask']),
      high: _str(json['high']),
      low: _str(json['low']),
      open: _str(json['open']),
      lowCircuitLimit: _str(json['lowCircuitLimit']),
      upCircuitLimit: _str(json['upCircuitLimit']),
      volume: _str(json['volume']),
      displayName: _str(json['displayName']),
      date: _strOrNull(json['date']),
      time: _strOrNull(json['time']),
      priceArrow: _strOrNull(json['priceArrow']),
      close: _str(json['close']),
      bidSize: _str(json['bidSize']),
      askSize: _str(json['askSize']),
      averagePrice: _str(json['averagePrice']),
      averageVolume: _strOrNull(json['averageVolume']),
      exchangeType: _str(json['exchangeType']),
      lotSize: _str(json['lotSize']),
      deviation: _str(json['deviation']),
      actualDeviation: _str(json['actualDeviation']),
      noOfDaysForAverage: _str(json['noOfDaysForAverage']),
      yearHighDate: _strOrNull(json['yearHighDate']),
      yearLowDate: _strOrNull(json['yearLowDate']),
      tick: _str(json['tick']),
      totalShareOutstanding: _str(json['totalShareOutstanding']),
      marketCap: _str(json['marketCap']),
      shortTermTrends: _str(json['shortTermTrends']),
      longTermTrends: _str(json['longTermTrends']),
      sma: _strOrNull(json['sma']),
      overallRating: _str(json['overallRating']),
      description: _str(json['description']),
      isin: _str(json['isInId']),
      ylow: _strOrNull(json['ylow']),
      yhigh: _strOrNull(json['yhigh']),
    );
  }

  /// Converts to the common [StockModel] shown by the watchlist screen.
  StockModel toStockModel() => StockModel(
    tickerId: tickerId,
    companyName: displayName,
    price: price,
    percentChange: percentChange,
    netChange: netChange,
    bid: bid,
    ask: ask,
    high: high,
    low: low,
    open: open,
    lowCircuitLimit: lowCircuitLimit,
    upCircuitLimit: upCircuitLimit,
    volume: volume,
    close: close,
    overallRating: overallRating,
    shortTermTrends: shortTermTrends,
    longTermTrends: longTermTrends,
    yearLow: ylow ?? '',
    yearHigh: yhigh ?? '',
  );
}

/// IndianAPI sends some fields as numbers and some as strings; accept both.
String _str(Object? v) => v == null ? '' : v.toString();

String? _strOrNull(Object? v) => v?.toString();
