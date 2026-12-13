// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_dtos.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

OrderSummaryDto _$OrderSummaryDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('OrderSummaryDto', json, ($checkedConvert) {
      final val = OrderSummaryDto(
        id: $checkedConvert('id', (v) => v as String),
        status: $checkedConvert('status', (v) => v as String),
        customerName: $checkedConvert('customerName', (v) => v as String),
        destinationCity: $checkedConvert('destinationCity', (v) => v as String),
        codCents: $checkedConvert('codCents', (v) => (v as num).toInt()),
        createdAt: $checkedConvert(
          'createdAt',
          (v) => DateTime.parse(v as String),
        ),
      );
      return val;
    });

PageMetaDto _$PageMetaDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PageMetaDto', json, ($checkedConvert) {
      final val = PageMetaDto(
        page: $checkedConvert('page', (v) => (v as num).toInt()),
        limit: $checkedConvert('limit', (v) => (v as num).toInt()),
        total: $checkedConvert('total', (v) => (v as num).toInt()),
        hasMore: $checkedConvert('hasMore', (v) => v as bool),
      );
      return val;
    });

OrderDto _$OrderDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('OrderDto', json, ($checkedConvert) {
      final val = OrderDto(
        id: $checkedConvert('id', (v) => v as String),
        status: $checkedConvert('status', (v) => v as String),
        codCents: $checkedConvert('codCents', (v) => (v as num).toInt()),
        deliveryChargeCents: $checkedConvert(
          'deliveryChargeCents',
          (v) => (v as num).toInt(),
        ),
        weightKg: $checkedConvert('weightKg', (v) => (v as num).toDouble()),
        createdAt: $checkedConvert(
          'createdAt',
          (v) => DateTime.parse(v as String),
        ),
        merchant: $checkedConvert(
          'merchant',
          (v) => OrderMerchantDto.fromJson(v as Map<String, dynamic>),
        ),
        customer: $checkedConvert(
          'customer',
          (v) => OrderCustomerDto.fromJson(v as Map<String, dynamic>),
        ),
      );
      return val;
    });

OrderMerchantDto _$OrderMerchantDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('OrderMerchantDto', json, ($checkedConvert) {
      final val = OrderMerchantDto(
        name: $checkedConvert('name', (v) => v as String),
        code: $checkedConvert('code', (v) => v as String),
        pickupAddress: $checkedConvert('pickupAddress', (v) => v as String),
        originCity: $checkedConvert('originCity', (v) => v as String),
        originWarehouse: $checkedConvert('originWarehouse', (v) => v as String),
      );
      return val;
    });

OrderCustomerDto _$OrderCustomerDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('OrderCustomerDto', json, ($checkedConvert) {
      final val = OrderCustomerDto(
        name: $checkedConvert('name', (v) => v as String),
        city: $checkedConvert('city', (v) => v as String),
        phone: $checkedConvert('phone', (v) => v as String),
        destinationCity: $checkedConvert('destinationCity', (v) => v as String),
        destinationWarehouse: $checkedConvert(
          'destinationWarehouse',
          (v) => v as String,
        ),
        email: $checkedConvert('email', (v) => v as String?),
      );
      return val;
    });

OrderEventDto _$OrderEventDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('OrderEventDto', json, ($checkedConvert) {
      final val = OrderEventDto(
        status: $checkedConvert('status', (v) => v as String),
        actorName: $checkedConvert('actorName', (v) => v as String),
        actorRole: $checkedConvert('actorRole', (v) => v as String),
        createdAt: $checkedConvert(
          'createdAt',
          (v) => DateTime.parse(v as String),
        ),
        note: $checkedConvert('note', (v) => v as String?),
      );
      return val;
    });

InvoiceDto _$InvoiceDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('InvoiceDto', json, ($checkedConvert) {
      final val = InvoiceDto(
        status: $checkedConvert('status', (v) => v as String),
        amountCents: $checkedConvert('amountCents', (v) => (v as num).toInt()),
        actorName: $checkedConvert('actorName', (v) => v as String),
        actorRole: $checkedConvert('actorRole', (v) => v as String),
        createdAt: $checkedConvert(
          'createdAt',
          (v) => DateTime.parse(v as String),
        ),
      );
      return val;
    });
