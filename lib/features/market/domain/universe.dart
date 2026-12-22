import 'market_models.dart';

/// 50 large-cap NSE stocks used for scans, signals and heatmaps, so these
/// features work without a paid data key. All symbols were checked against
/// Yahoo Finance in December 2026. This is not the official Nifty 50 list.
const largeCapUniverse = <SymbolInfo>[
  SymbolInfo(
    symbol: 'RELIANCE.NS',
    name: 'Reliance Industries',
    sector: 'Energy',
  ),
  SymbolInfo(symbol: 'HDFCBANK.NS', name: 'HDFC Bank', sector: 'Banks'),
  SymbolInfo(symbol: 'ICICIBANK.NS', name: 'ICICI Bank', sector: 'Banks'),
  SymbolInfo(symbol: 'SBIN.NS', name: 'State Bank of India', sector: 'Banks'),
  SymbolInfo(
    symbol: 'KOTAKBANK.NS',
    name: 'Kotak Mahindra Bank',
    sector: 'Banks',
  ),
  SymbolInfo(symbol: 'AXISBANK.NS', name: 'Axis Bank', sector: 'Banks'),
  SymbolInfo(symbol: 'INDUSINDBK.NS', name: 'IndusInd Bank', sector: 'Banks'),
  SymbolInfo(symbol: 'TCS.NS', name: 'Tata Consultancy Services', sector: 'IT'),
  SymbolInfo(symbol: 'INFY.NS', name: 'Infosys', sector: 'IT'),
  SymbolInfo(symbol: 'HCLTECH.NS', name: 'HCL Technologies', sector: 'IT'),
  SymbolInfo(symbol: 'WIPRO.NS', name: 'Wipro', sector: 'IT'),
  SymbolInfo(symbol: 'TECHM.NS', name: 'Tech Mahindra', sector: 'IT'),
  SymbolInfo(symbol: 'BHARTIARTL.NS', name: 'Bharti Airtel', sector: 'Telecom'),
  SymbolInfo(symbol: 'ITC.NS', name: 'ITC', sector: 'FMCG'),
  SymbolInfo(
    symbol: 'HINDUNILVR.NS',
    name: 'Hindustan Unilever',
    sector: 'FMCG',
  ),
  SymbolInfo(symbol: 'NESTLEIND.NS', name: 'Nestlé India', sector: 'FMCG'),
  SymbolInfo(
    symbol: 'TATACONSUM.NS',
    name: 'Tata Consumer Products',
    sector: 'FMCG',
  ),
  SymbolInfo(symbol: 'ASIANPAINT.NS', name: 'Asian Paints', sector: 'Consumer'),
  SymbolInfo(symbol: 'TITAN.NS', name: 'Titan Company', sector: 'Consumer'),
  SymbolInfo(symbol: 'TRENT.NS', name: 'Trent', sector: 'Consumer'),
  SymbolInfo(
    symbol: 'ETERNAL.NS',
    name: 'Eternal (Zomato)',
    sector: 'Consumer',
  ),
  SymbolInfo(symbol: 'LT.NS', name: 'Larsen & Toubro', sector: 'Infra'),
  SymbolInfo(
    symbol: 'ULTRACEMCO.NS',
    name: 'UltraTech Cement',
    sector: 'Infra',
  ),
  SymbolInfo(symbol: 'GRASIM.NS', name: 'Grasim Industries', sector: 'Infra'),
  SymbolInfo(
    symbol: 'ADANIPORTS.NS',
    name: 'Adani Ports & SEZ',
    sector: 'Infra',
  ),
  SymbolInfo(symbol: 'ADANIENT.NS', name: 'Adani Enterprises', sector: 'Infra'),
  SymbolInfo(symbol: 'BEL.NS', name: 'Bharat Electronics', sector: 'Infra'),
  SymbolInfo(symbol: 'INDIGO.NS', name: 'InterGlobe Aviation', sector: 'Infra'),
  SymbolInfo(symbol: 'M&M.NS', name: 'Mahindra & Mahindra', sector: 'Auto'),
  SymbolInfo(symbol: 'MARUTI.NS', name: 'Maruti Suzuki', sector: 'Auto'),
  SymbolInfo(
    symbol: 'TMPV.NS',
    name: 'Tata Motors Passenger Vehicles',
    sector: 'Auto',
  ),
  SymbolInfo(symbol: 'BAJAJ-AUTO.NS', name: 'Bajaj Auto', sector: 'Auto'),
  SymbolInfo(symbol: 'EICHERMOT.NS', name: 'Eicher Motors', sector: 'Auto'),
  SymbolInfo(symbol: 'BAJFINANCE.NS', name: 'Bajaj Finance', sector: 'Finance'),
  SymbolInfo(symbol: 'BAJAJFINSV.NS', name: 'Bajaj Finserv', sector: 'Finance'),
  SymbolInfo(
    symbol: 'SHRIRAMFIN.NS',
    name: 'Shriram Finance',
    sector: 'Finance',
  ),
  SymbolInfo(
    symbol: 'JIOFIN.NS',
    name: 'Jio Financial Services',
    sector: 'Finance',
  ),
  SymbolInfo(
    symbol: 'HDFCLIFE.NS',
    name: 'HDFC Life Insurance',
    sector: 'Finance',
  ),
  SymbolInfo(
    symbol: 'SBILIFE.NS',
    name: 'SBI Life Insurance',
    sector: 'Finance',
  ),
  SymbolInfo(
    symbol: 'SUNPHARMA.NS',
    name: 'Sun Pharmaceutical',
    sector: 'Pharma',
  ),
  SymbolInfo(symbol: 'CIPLA.NS', name: 'Cipla', sector: 'Pharma'),
  SymbolInfo(
    symbol: 'DRREDDY.NS',
    name: "Dr. Reddy's Laboratories",
    sector: 'Pharma',
  ),
  SymbolInfo(
    symbol: 'APOLLOHOSP.NS',
    name: 'Apollo Hospitals',
    sector: 'Pharma',
  ),
  SymbolInfo(symbol: 'TATASTEEL.NS', name: 'Tata Steel', sector: 'Metals'),
  SymbolInfo(symbol: 'JSWSTEEL.NS', name: 'JSW Steel', sector: 'Metals'),
  SymbolInfo(
    symbol: 'HINDALCO.NS',
    name: 'Hindalco Industries',
    sector: 'Metals',
  ),
  SymbolInfo(symbol: 'COALINDIA.NS', name: 'Coal India', sector: 'Energy'),
  SymbolInfo(symbol: 'ONGC.NS', name: 'ONGC', sector: 'Energy'),
  SymbolInfo(symbol: 'NTPC.NS', name: 'NTPC', sector: 'Power'),
  SymbolInfo(
    symbol: 'POWERGRID.NS',
    name: 'Power Grid Corporation',
    sector: 'Power',
  ),
];

/// Headline Indian indices.
const indianIndices = <SymbolInfo>[
  SymbolInfo(symbol: '^NSEI', name: 'Nifty 50', type: 'INDEX'),
  SymbolInfo(symbol: '^NSEBANK', name: 'Bank Nifty', type: 'INDEX'),
  SymbolInfo(symbol: '^BSESN', name: 'Sensex', type: 'INDEX'),
  SymbolInfo(symbol: '^INDIAVIX', name: 'India VIX', type: 'INDEX'),
];

/// NSE sector indices for the sector heatmap.
const sectorIndices = <SymbolInfo>[
  SymbolInfo(symbol: '^NSEBANK', name: 'Bank', type: 'INDEX'),
  SymbolInfo(symbol: '^CNXIT', name: 'IT', type: 'INDEX'),
  SymbolInfo(symbol: '^CNXAUTO', name: 'Auto', type: 'INDEX'),
  SymbolInfo(symbol: '^CNXPHARMA', name: 'Pharma', type: 'INDEX'),
  SymbolInfo(symbol: '^CNXFMCG', name: 'FMCG', type: 'INDEX'),
  SymbolInfo(symbol: '^CNXMETAL', name: 'Metal', type: 'INDEX'),
  SymbolInfo(symbol: '^CNXENERGY', name: 'Energy', type: 'INDEX'),
  SymbolInfo(symbol: '^CNXFIN', name: 'Financials', type: 'INDEX'),
  SymbolInfo(symbol: '^CNXREALTY', name: 'Realty', type: 'INDEX'),
  SymbolInfo(symbol: '^CNXINFRA', name: 'Infra', type: 'INDEX'),
  SymbolInfo(symbol: '^CNXPSUBANK', name: 'PSU Bank', type: 'INDEX'),
  SymbolInfo(symbol: '^CNXMEDIA', name: 'Media', type: 'INDEX'),
];

/// Global markets, commodities and currency that move Indian markets.
const globalCues = <SymbolInfo>[
  SymbolInfo(symbol: '^GSPC', name: 'S&P 500', type: 'INDEX', exchange: 'US'),
  SymbolInfo(symbol: '^IXIC', name: 'Nasdaq', type: 'INDEX', exchange: 'US'),
  SymbolInfo(symbol: '^DJI', name: 'Dow Jones', type: 'INDEX', exchange: 'US'),
  SymbolInfo(
    symbol: '^N225',
    name: 'Nikkei 225',
    type: 'INDEX',
    exchange: 'Japan',
  ),
  SymbolInfo(
    symbol: '^HSI',
    name: 'Hang Seng',
    type: 'INDEX',
    exchange: 'Hong Kong',
  ),
  SymbolInfo(symbol: '^FTSE', name: 'FTSE 100', type: 'INDEX', exchange: 'UK'),
  SymbolInfo(
    symbol: 'CL=F',
    name: 'Crude oil',
    type: 'FUTURE',
    exchange: 'USD/bbl',
  ),
  SymbolInfo(symbol: 'GC=F', name: 'Gold', type: 'FUTURE', exchange: 'USD/oz'),
  SymbolInfo(
    symbol: 'INR=X',
    name: 'USD/INR',
    type: 'CURRENCY',
    exchange: '₹ per \$',
  ),
];

/// Looks up a universe or index entry by Yahoo symbol.
SymbolInfo? knownSymbol(String symbol) {
  for (final list in [
    largeCapUniverse,
    indianIndices,
    sectorIndices,
    globalCues,
  ]) {
    for (final s in list) {
      if (s.symbol == symbol) return s;
    }
  }
  return null;
}
