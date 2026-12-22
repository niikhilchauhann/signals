import 'package:intl/intl.dart';

/// Number formatting in Indian style (lakh/crore grouping).
abstract final class Fmt {
  static final _price = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );
  static final _whole = NumberFormat.decimalPattern('en_IN');
  static final _decimal = NumberFormat('#,##,##0.00', 'en_IN');

  /// ₹1,23,456.70, or an em dash when unknown.
  static String price(num? v) => v == null ? '—' : _price.format(v);

  /// 1,23,456.70 (no currency symbol).
  static String decimal(num? v) => v == null ? '—' : _decimal.format(v);

  /// 25,609 (rounded, for index levels).
  static String whole(num? v) => v == null ? '—' : _whole.format(v.round());

  /// +1.23% or −0.45% (true minus sign), or an em dash when unknown.
  static String percent(num? v, {int digits = 2}) {
    if (v == null) return '—';
    final sign = v > 0 ? '+' : (v < 0 ? '−' : '');
    return '$sign${v.abs().toStringAsFixed(digits)}%';
  }

  /// 1.2K, 3.4L, 5.6Cr for volumes and market caps.
  static String compact(num? v) {
    if (v == null) return '—';
    final a = v.abs();
    String f(double x, String s) => '${x.toStringAsFixed(x >= 100 ? 0 : 1)}$s';
    if (a >= 1e7) return f(v / 1e7, 'Cr');
    if (a >= 1e5) return f(v / 1e5, 'L');
    if (a >= 1e3) return f(v / 1e3, 'K');
    return v.toStringAsFixed(0);
  }

  /// "just now", "5 min ago", "3 h ago", "2 days ago" or a date.
  static String relative(DateTime t, {DateTime? now}) {
    final d = (now ?? DateTime.now()).difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inHours < 1) return '${d.inMinutes} min ago';
    if (d.inDays < 1) return '${d.inHours} h ago';
    if (d.inDays < 7) return '${d.inDays} day${d.inDays == 1 ? '' : 's'} ago';
    return DateFormat('d MMM yyyy').format(t);
  }

  /// Parses API strings like "1,234.50", "+2.3%", "₹ 99" into a number.
  static double? parse(String? s) {
    if (s == null) return null;
    final cleaned = s
        .replaceAll(RegExp(r'[^0-9.\-−+]'), '')
        .replaceAll('−', '-');
    if (cleaned.isEmpty || cleaned == '-' || cleaned == '+') return null;
    return double.tryParse(cleaned);
  }
}
