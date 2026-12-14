import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/core/utils/formatters.dart';

void main() {
  group('compact', () {
    test('the cases from the brief', () {
      expect(Formatters.compact(3100), '3.1k');
      expect(Formatters.compact(678700), '678.7k');
    });

    test('small numbers stay as they are', () {
      expect(Formatters.compact(0), '0');
      expect(Formatters.compact(60), '60');
      expect(Formatters.compact(999), '999');
    });

    test('a trailing .0 is dropped', () {
      expect(Formatters.compact(1000), '1k');
      expect(Formatters.compact(3000), '3k');
      expect(Formatters.compact(1049), '1k');
    });

    test('rounds to one decimal', () {
      expect(Formatters.compact(1050), '1.1k');
      expect(Formatters.compact(12345), '12.3k');
    });

    test('moves up a unit instead of showing 1000k', () {
      expect(Formatters.compact(999949), '999.9k');
      expect(Formatters.compact(999950), '1M');
      expect(Formatters.compact(1250000), '1.3M');
      expect(Formatters.compact(2500000000), '2.5B');
    });

    test('negative numbers keep their sign', () {
      expect(Formatters.compact(-3100), '-3.1k');
    });
  });

  group('lkr', () {
    test('the case from the brief', () {
      expect(Formatters.lkr(25000), 'LKR 250.00');
    });

    test('cents and grouping', () {
      expect(Formatters.lkr(0), 'LKR 0.00');
      expect(Formatters.lkr(5), 'LKR 0.05');
      expect(Formatters.lkr(199), 'LKR 1.99');
      expect(Formatters.lkr(2630000), 'LKR 26,300.00');
      expect(Formatters.lkr(318698000), 'LKR 3,186,980.00');
    });

    test('exact for large amounts', () {
      expect(Formatters.lkr(900719925474099), 'LKR 9,007,199,254,740.99');
    });

    test('negative amounts', () {
      expect(Formatters.lkr(-25050), 'LKR -250.50');
    });
  });

  test('count groups thousands', () {
    expect(Formatters.count(1234), '1,234');
  });

  test('percent', () {
    expect(Formatters.percent(0.2667), '26.7%');
    expect(Formatters.percent(0.05), '5%');
    expect(Formatters.percent(1), '100%');
  });

  group('colomboDateTime', () {
    test('shows UTC as Colombo time, UTC+05:30', () {
      expect(
        Formatters.colomboDateTime(DateTime.utc(2026, 12, 6, 12, 34, 24)),
        '06/12/2026 18:04',
      );
    });

    test('crosses midnight into the next Colombo day', () {
      expect(
        Formatters.colomboDateTime(DateTime.utc(2026, 12, 31, 19, 0)),
        '01/01/2027 00:30',
      );
    });

    test('ignores the device time zone of a local DateTime', () {
      final instant = DateTime.utc(2023, 6, 2, 9, 19);
      expect(Formatters.colomboDateTime(instant.toLocal()), '02/06/2023 14:49');
    });
  });

  test('weight drops trailing zeros', () {
    expect(Formatters.weight(1), '1kg');
    expect(Formatters.weight(0.7), '0.7kg');
    expect(Formatters.weight(0.75), '0.75kg');
    expect(Formatters.weight(10), '10kg');
    expect(Formatters.weight(2.504), '2.5kg');
  });

  group('colomboArrival', () {
    final now = DateTime.utc(2026, 12, 14, 3); // 08:30 in Colombo.

    test('today shows the time only, lower case', () {
      // 11:00 UTC is 4:30 pm in Colombo.
      expect(
        Formatters.colomboArrival(DateTime.utc(2026, 12, 14, 11), now: now),
        '4:30 pm',
      );
      expect(
        Formatters.colomboArrival(DateTime.utc(2026, 12, 14, 3, 35), now: now),
        '9:05 am',
      );
    });

    test('another day adds the date', () {
      expect(
        Formatters.colomboArrival(DateTime.utc(2026, 12, 15, 11), now: now),
        '15 Dec, 4:30 pm',
      );
    });

    test('the day is Colombo\'s, not UTC\'s', () {
      // 19:00 UTC on the 13th is 00:30 on the 14th in Colombo.
      expect(
        Formatters.colomboArrival(DateTime.utc(2026, 12, 13, 19), now: now),
        '12:30 am',
      );
    });
  });
}
