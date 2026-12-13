import 'package:flutter_test/flutter_test.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:merchant_tracker/features/orders/data/order_dtos.dart';
import 'package:merchant_tracker/features/orders/domain/invoice.dart';
import 'package:merchant_tracker/features/orders/domain/order_status.dart';

import '../../../fixtures/fixture.dart';

Map<String, dynamic> _json(String name) => fixtureJson('orders/$name');

Map<String, dynamic> _data(String name) =>
    _json(name)['data'] as Map<String, dynamic>;

List<Map<String, dynamic>> _items(String name) =>
    (_json(name)['data'] as List).cast<Map<String, dynamic>>();

OrderPageDto _page(String name) {
  final json = _json(name);
  return OrderPageDto(
    items: [
      for (final item in (json['data'] as List).cast<Map<String, dynamic>>())
        OrderSummaryDto.fromJson(item),
    ],
    meta: PageMetaDto.fromJson(json['meta'] as Map<String, dynamic>),
  );
}

void main() {
  group('orders list', () {
    test('first page of all orders', () {
      final page = _page('list_all_page1.json').toEntity();

      expect(page.items, hasLength(20));
      expect(page.page, 1);
      expect(page.limit, 20);
      expect(page.total, 60);
      expect(page.hasMore, isTrue);
    });

    test('last page has no more', () {
      final page = _page('list_all_page3.json').toEntity();

      expect(page.page, 3);
      expect(page.hasMore, isFalse);
      final first = page.items.first;
      expect(first.id, 'CF0003766');
      expect(first.status, OrderStatus.delivered);
      expect(first.customerName, 'Ms. Tharushi Nazeer');
      expect(first.destinationCity, 'Negombo');
      expect(first.codCents, 33498000);
      expect(first.createdAt, DateTime.utc(2026, 12, 4, 9, 20, 30));
      expect(first.createdAt.isUtc, isTrue);
    });

    test('a status filter returns only that status', () {
      final page = _page('list_delivered.json').toEntity();

      expect(page.items, isNotEmpty);
      expect(page.items.map((o) => o.status).toSet(), {OrderStatus.delivered});
    });

    test('the empty example', () {
      final page = _page('list_empty.json').toEntity();

      expect(page.items, isEmpty);
      expect(page.total, 0);
      expect(page.hasMore, isFalse);
    });

    test('an unknown status code becomes unknown', () {
      final row = _page('list_unknown_status.json').toEntity().items.single;

      expect(row.status, OrderStatus.unknown);
    });
  });

  group('order details', () {
    test('parses merchant and customer details, money in cents', () {
      final order = OrderDto.fromJson(_data('details_CF0003068.json'))
          .toEntity();

      expect(order.id, 'CF0003068');
      expect(order.status, OrderStatus.draft);
      expect(order.codCents, 599000);
      expect(order.deliveryChargeCents, 45000);
      expect(order.weightKg, 0.27);
      expect(order.createdAt, DateTime.utc(2026, 12, 13, 1, 42, 59));
      expect(order.merchant.name, 'Iphone Store');
      expect(order.merchant.code, 'MC-0002');
      expect(order.merchant.originWarehouse, 'Colombo Central Hub');
      expect(order.customer.name, 'Mr. Tharindu Sivakumar');
      expect(order.customer.phone, '0720003057');
      expect(order.customer.email, 'tharindu.sivakumar82@example.com');
      expect(order.customer.destinationWarehouse, 'Trincomalee Hub');
    });

    test('an unknown status code becomes unknown', () {
      final order = OrderDto.fromJson(_data('details_unknown_status.json'))
          .toEntity();

      expect(order.status, OrderStatus.unknown);
      expect(order.id, 'CF0003068');
    });

    test('a missing customer is rejected with its key', () {
      expect(
        () => OrderDto.fromJson(_data('details_missing_customer.json')),
        throwsA(
          isA<CheckedFromJsonException>().having(
            (e) => e.key,
            'key',
            'customer',
          ),
        ),
      );
    });

    test('a blank customer email becomes null', () {
      final json = _data('details_CF0003068.json');
      final customer = Map<String, dynamic>.of(
        json['customer'] as Map<String, dynamic>,
      )..['email'] = '  ';

      expect(OrderCustomerDto.fromJson(customer).toEntity().email, isNull);
    });
  });

  group('history', () {
    test('every step of a delivered order, newest first', () {
      final events = [
        for (final item in _items('history_CF0003086.json'))
          OrderEventDto.fromJson(item).toEntity(),
      ];

      expect(events, hasLength(9));
      expect(events.first.status, OrderStatus.delivered);
      expect(events.first.actorName, 'Hub Operator');
      expect(events.first.actorRole, 'Warehouse Staff');
      expect(events.first.note, startsWith('Delivered.'));
      expect(events.last.status, OrderStatus.draft);
      for (var i = 1; i < events.length; i++) {
        expect(
          events[i - 1].createdAt.isAfter(events[i].createdAt),
          isTrue,
          reason: 'event $i',
        );
      }
    });

    test('an unknown status code becomes unknown', () {
      final event = OrderEventDto.fromJson(
        _items('history_unknown_status.json').single,
      ).toEntity();

      expect(event.status, OrderStatus.unknown);
    });

    test('a missing note becomes empty', () {
      final json = Map<String, dynamic>.of(
        _items('history_CF0003068.json').single,
      )..remove('note');

      expect(OrderEventDto.fromJson(json).toEntity().note, '');
    });
  });

  group('invoices', () {
    test('paid, deposited, approved, pending with amounts in cents', () {
      final invoices = [
        for (final item in _items('invoices_CF0003086.json'))
          InvoiceDto.fromJson(item).toEntity(),
      ];

      expect(invoices.map((i) => i.status), [
        InvoiceStatus.paid,
        InvoiceStatus.deposited,
        InvoiceStatus.approved,
        InvoiceStatus.pending,
      ]);
      expect(invoices.first.amountCents, 9653000);
      expect(invoices.first.actorName, 'Demo Admin');
      expect(invoices.first.createdAt, DateTime.utc(2026, 12, 11, 1, 23, 12));
    });

    test('a draft order has none', () {
      expect(_items('invoices_CF0003068.json'), isEmpty);
    });

    test('an unknown invoice status becomes unknown', () {
      final invoice = InvoiceDto.fromJson(
        _items('invoices_unknown_status.json').single,
      ).toEntity();

      expect(invoice.status, InvoiceStatus.unknown);
    });

    test('codes are matched without case or spaces', () {
      expect(InvoiceStatus.fromCode(' Paid '), InvoiceStatus.paid);
      expect(InvoiceStatus.fromCode(null), InvoiceStatus.unknown);
    });
  });
}
