import 'package:intl/intl.dart';

/// Number and money formats for the UI. Money arrives as whole cents and is
/// only turned into text here.
abstract final class Formatters {
  static final NumberFormat _grouped = NumberFormat('#,##0', 'en_US');

  /// A short count for cards: 999 stays "999", 3,100 becomes "3.1k",
  /// 678,700 becomes "678.7k" and 1,250,000 becomes "1.3M". One decimal at
  /// most, and a trailing ".0" is dropped ("3k", not "3.0k").
  static String compact(int value) {
    final sign = value < 0 ? '-' : '';
    final n = value.abs();
    if (n < 1000) return '$sign$n';

    const units = ['k', 'M', 'B'];
    var scaled = n / 1000;
    var unit = 0;
    // Round first, so 999,950 becomes "1M" rather than "1000k".
    while (_oneDecimal(scaled) >= 1000 && unit < units.length - 1) {
      scaled /= 1000;
      unit++;
    }
    final rounded = _oneDecimal(scaled);
    final text = rounded == rounded.truncateToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
    return '$sign$text${units[unit]}';
  }

  /// Cents as Sri Lankan rupees: 25,000 becomes "LKR 250.00" and
  /// 318,698,000 becomes "LKR 3,186,980.00". Integer maths only, so no
  /// rounding errors.
  static String lkr(int cents) => 'LKR ${amount(cents)}';

  /// Cents as a plain amount with two decimals, without the currency:
  /// 5,037,150 becomes "50,371.50". For tight spaces with "LKR" nearby.
  static String amount(int cents) {
    final sign = cents < 0 ? '-' : '';
    final abs = cents.abs();
    final rupees = _grouped.format(abs ~/ 100);
    final rest = (abs % 100).toString().padLeft(2, '0');
    return '$sign$rupees.$rest';
  }

  /// Cents as a short rupee figure for cards: 2,630,000 cents (LKR 26,300)
  /// becomes "26.3k". Rounded to whole rupees first.
  static String compactRupees(int cents) => compact((cents / 100).round());

  /// A count with thousands separators: 1234 becomes "1,234".
  static String count(int value) => _grouped.format(value);

  /// "1 order" or "12 orders".
  static String orderCount(int n) => n == 1 ? '1 order' : '$n orders';

  /// A 0 to 1 ratio as a percentage with at most one decimal: 0.2667
  /// becomes "26.7%" and 0.05 becomes "5%".
  static String percent(double ratio) {
    final value = (ratio * 1000).round() / 10;
    final text = value == value.truncateToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return '$text%';
  }

  /// Sri Lanka has used UTC+05:30 all year, with no daylight saving,
  /// since 2006, so a fixed offset is exact for every order date.
  static const _colomboOffset = Duration(hours: 5, minutes: 30);

  static final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm', 'en_US');

  /// A UTC instant as Asia/Colombo wall-clock time:
  /// 2026-12-06T12:34:24Z becomes "06/12/2026 18:04".
  static String colomboDateTime(DateTime instant) =>
      _dateTime.format(instant.toUtc().add(_colomboOffset));

  static final DateFormat _stamp = DateFormat('yyyyMMdd_HHmm', 'en_US');

  /// A UTC instant as a Colombo-time stamp for file names:
  /// 2026-12-13T13:15:00Z becomes "20261213_1845".
  static String colomboFileStamp(DateTime instant) =>
      _stamp.format(instant.toUtc().add(_colomboOffset));

  static final DateFormat _time = DateFormat('h:mm a', 'en_US');
  static final DateFormat _dayMonth = DateFormat('d MMM', 'en_US');

  /// An arrival time in Colombo, lower-case: "4:30 pm" when it falls on
  /// [now]'s Colombo date, otherwise with the day: "15 Dec, 4:30 pm".
  static String colomboArrival(DateTime instant, {required DateTime now}) {
    final local = instant.toUtc().add(_colomboOffset);
    final today = now.toUtc().add(_colomboOffset);
    final time = _time.format(local).toLowerCase();
    final sameDay =
        local.year == today.year &&
        local.month == today.month &&
        local.day == today.day;
    return sameDay ? time : '${_dayMonth.format(local)}, $time';
  }

  /// A weight in kilograms, as in the Figma: 1.0 becomes "1kg", 0.75
  /// becomes "0.75kg". At most two decimals, trailing zeros dropped.
  static String weight(double kg) {
    var text = kg.toStringAsFixed(2);
    text = text.replaceFirst(RegExp(r'\.?0+$'), '');
    return '${text}kg';
  }

  static double _oneDecimal(double value) => (value * 10).round() / 10;
}
