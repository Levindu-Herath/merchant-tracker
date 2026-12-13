import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant_tracker/features/orders/data/orders_workbook.dart';
import 'package:merchant_tracker/features/orders/domain/order.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';

import '../order_fixtures.dart';

Order _order(String id, {int cod = 25050, int charge = 45000}) => Order(
  id: id,
  status: OrderStatus.outForDelivery,
  codCents: cod,
  deliveryChargeCents: charge,
  weightKg: 0.75,
  createdAt: DateTime.utc(2026, 12, 6, 12, 34),
  merchant: testOrder.merchant,
  customer: testOrder.customer,
);

void main() {
  final orders = [_order('CF0001'), _order('CF0002', cod: 9698000)];
  late Sheet sheet;
  late List<int> bytes;

  setUp(() {
    bytes = OrdersWorkbook.build(orders);
    sheet = Excel.decodeBytes(bytes)[OrdersWorkbook.sheetName];
  });

  String? text(int row, int col) => sheet
      .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
      .value
      ?.toString();

  /// A numeric cell as a number. Whole values such as 450.00 read back
  /// as integers.
  num number(int row, int col) => switch (sheet
      .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row))
      .value) {
    DoubleCellValue(:final value) => value,
    IntCellValue(:final value) => value,
    final other => throw StateError('not a number: $other'),
  };

  test('one sheet named Orders', () {
    final excel = Excel.decodeBytes(bytes);
    expect(excel.tables.keys, [OrdersWorkbook.sheetName]);
  });

  test('header row in order, and bold', () {
    expect(
      [for (var c = 0; c < 9; c++) text(0, c)],
      [
        'Order ID',
        'Status',
        'Customer',
        'Phone',
        'Destination city',
        'COD (LKR)',
        'Delivery charge (LKR)',
        'Weight (kg)',
        'Created at (Asia/Colombo)',
      ],
    );
    for (var c = 0; c < 9; c++) {
      final style = sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0))
          .cellStyle;
      expect(style?.isBold, isTrue, reason: 'column $c');
    }
  });

  test('a header row plus one row per order', () {
    expect(sheet.maxRows, orders.length + 1);
  });

  test('an empty export is just the header', () {
    final empty = Excel.decodeBytes(OrdersWorkbook.build(const []));
    expect(empty[OrdersWorkbook.sheetName].maxRows, 1);
  });

  test('row values, with LKR from cents and Colombo time', () {
    expect(text(1, 0), 'CF0001');
    expect(text(1, 1), 'Out for Delivery');
    expect(text(1, 2), testOrder.customer.name);
    expect(text(1, 3), testOrder.customer.phone);
    expect(text(1, 4), testOrder.customer.destinationCity);
    expect(number(1, 5), 250.50);
    expect(number(1, 6), 450.00);
    expect(number(2, 5), 96980.00);
    expect(number(1, 7), 0.75);
    // 12:34 UTC is 18:04 in Colombo.
    expect(text(1, 8), '06/12/2026 18:04');
  });

  test('rupees from cents', () {
    expect(OrdersWorkbook.rupees(25000), 250);
    expect(OrdersWorkbook.rupees(5037150), 50371.5);
    expect(OrdersWorkbook.rupees(1), 0.01);
  });

  test('the header row is frozen', () {
    final archive = ZipDecoder().decodeBytes(bytes);
    final sheets = archive.files.where(
      (f) => f.name.startsWith('xl/worksheets/') && f.name.endsWith('.xml'),
    );
    expect(sheets, isNotEmpty);
    for (final f in sheets) {
      final xml = utf8.decode(f.content as List<int>);
      expect(xml, contains('<pane ySplit="1" topLeftCell="A2"'));
      expect(xml, contains('state="frozen"'));
      // Exactly one pane, inside the sheet view.
      expect('<pane '.allMatches(xml), hasLength(1));
      expect(RegExp(r'<sheetView[^>]*>\s*<pane').hasMatch(xml), isTrue);
    }
  });

  test('freezing twice changes nothing', () {
    final again = OrdersWorkbook.freezeHeaderRow(bytes);
    final xml = utf8.decode(
      ZipDecoder()
              .decodeBytes(again)
              .files
              .firstWhere(
                (f) =>
                    f.name.startsWith('xl/worksheets/') &&
                    f.name.endsWith('.xml'),
              )
              .content
          as List<int>,
    );
    expect('<pane '.allMatches(xml), hasLength(1));
  });
}
