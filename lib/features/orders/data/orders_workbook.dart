import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';

import '../../../core/utils/formatters.dart';
import '../domain/order.dart';

/// Builds the orders .xlsx: one sheet, a bold header row frozen at the
/// top, one row per order.
abstract final class OrdersWorkbook {
  /// Name of the sheet.
  static const sheetName = 'Orders';

  /// Column headings, in order.
  static const headers = [
    'Order ID',
    'Status',
    'Customer',
    'Phone',
    'Destination city',
    'COD (LKR)',
    'Delivery charge (LKR)',
    'Weight (kg)',
    'Created at (Asia/Colombo)',
  ];

  static const _widths = [14.0, 22.0, 26.0, 14.0, 18.0, 14.0, 20.0, 12.0, 24.0];

  /// The .xlsx bytes for [orders], in the order given.
  ///
  /// Money goes in as rupees with two decimals, from integer cents, so a
  /// spreadsheet can sum it; the date is Colombo time as text, so it reads
  /// the same in any time zone.
  static Uint8List build(List<Order> orders) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet()!;
    excel.rename(defaultSheet, sheetName);
    final sheet = excel[sheetName];

    sheet.appendRow([for (final h in headers) TextCellValue(h)]);
    final bold = CellStyle(bold: true);
    for (var c = 0; c < headers.length; c++) {
      sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0))
              .cellStyle =
          bold;
      sheet.setColumnWidth(c, _widths[c]);
    }

    final money = CellStyle(numberFormat: NumFormat.standard_4);
    for (final order in orders) {
      sheet.appendRow([
        TextCellValue(order.id),
        TextCellValue(order.status.label),
        TextCellValue(order.customer.name),
        TextCellValue(order.customer.phone),
        TextCellValue(order.customer.destinationCity),
        DoubleCellValue(rupees(order.codCents)),
        DoubleCellValue(rupees(order.deliveryChargeCents)),
        DoubleCellValue(order.weightKg),
        TextCellValue(Formatters.colomboDateTime(order.createdAt)),
      ]);
      final row = sheet.maxRows - 1;
      for (final c in [5, 6]) {
        sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: row))
                .cellStyle =
            money;
      }
    }

    final bytes = excel.encode();
    if (bytes == null) throw StateError('excel produced no bytes');
    return freezeHeaderRow(bytes);
  }

  /// Cents as rupees: 25,050 becomes 250.5. Exact for any realistic
  /// amount, since cents fit well inside a double's 53-bit integer range.
  static double rupees(int cents) => cents / 100;

  /// Freezes row 1 of every sheet in an .xlsx. The excel package cannot,
  /// so this edits the sheet XML: an .xlsx is a zip of XML files, and a
  /// frozen row is a `<pane>` inside `<sheetView>`.
  static Uint8List freezeHeaderRow(List<int> xlsx) {
    final archive = ZipDecoder().decodeBytes(xlsx);
    final out = Archive();
    for (final file in archive.files) {
      if (file.isFile &&
          file.name.startsWith('xl/worksheets/') &&
          file.name.endsWith('.xml')) {
        final xml = _withFrozenRow(utf8.decode(file.content as List<int>));
        final data = utf8.encode(xml);
        out.addFile(ArchiveFile(file.name, data.length, data));
      } else {
        out.addFile(file);
      }
    }
    return Uint8List.fromList(ZipEncoder().encode(out)!);
  }

  static const _pane =
      '<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" '
      'state="frozen"/>'
      '<selection pane="bottomLeft" activeCell="A2" sqref="A2"/>';

  static String _withFrozenRow(String xml) {
    if (xml.contains('state="frozen"')) return xml;
    // <sheetView .../> becomes <sheetView ...>pane</sheetView>.
    final selfClosing = RegExp(r'<sheetView\b([^>]*?)\s*/>');
    if (selfClosing.hasMatch(xml)) {
      return xml.replaceFirstMapped(
        selfClosing,
        (m) => '<sheetView${m[1]}>$_pane</sheetView>',
      );
    }
    // <sheetView ...>...</sheetView>: the pane goes first inside it.
    final open = RegExp(r'<sheetView\b[^>]*>');
    if (open.hasMatch(xml)) {
      return xml.replaceFirstMapped(open, (m) => '${m[0]}$_pane');
    }
    // No sheetViews at all: add one before the cell data.
    return xml.replaceFirst(
      '<sheetData',
      '<sheetViews><sheetView workbookViewId="0">$_pane</sheetView>'
          '</sheetViews><sheetData',
    );
  }
}
