/// NSE cash-market hours: 9:15 am to 3:30 pm IST, Monday to Friday.
///
/// Exchange holidays are not modelled; on a holiday the app reports "open"
/// but prices simply do not move.
abstract final class MarketHours {
  static const _ist = Duration(hours: 5, minutes: 30);
  static const openMinute = 9 * 60 + 15;
  static const closeMinute = 15 * 60 + 30;

  static DateTime toIst(DateTime utc) => utc.toUtc().add(_ist);

  static bool isOpen(DateTime now) {
    final ist = toIst(now);
    if (ist.weekday > DateTime.friday) return false;
    final minute = ist.hour * 60 + ist.minute;
    return minute >= openMinute && minute < closeMinute;
  }

  /// Short human status, e.g. "Market open · closes 3:30 pm".
  static String status(DateTime now) {
    final ist = toIst(now);
    final minute = ist.hour * 60 + ist.minute;
    final weekend = ist.weekday > DateTime.friday;
    if (isOpen(now)) return 'Market open · closes 3:30 pm';
    if (!weekend && minute >= 9 * 60 && minute < openMinute) {
      return 'Pre-open · opens 9:15 am';
    }
    if (!weekend && minute < openMinute) return 'Market closed · opens 9:15 am';
    if (ist.weekday == DateTime.friday || weekend) {
      return 'Market closed · opens Monday 9:15 am';
    }
    return 'Market closed · opens tomorrow 9:15 am';
  }
}
