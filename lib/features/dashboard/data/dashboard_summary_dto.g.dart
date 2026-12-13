// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashboard_summary_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DashboardSummaryDto _$DashboardSummaryDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('DashboardSummaryDto', json, ($checkedConvert) {
      final val = DashboardSummaryDto(
        ordersCount: $checkedConvert('ordersCount', (v) => (v as num).toInt()),
        totalDeliveryChargeCents: $checkedConvert(
          'totalDeliveryChargeCents',
          (v) => (v as num).toInt(),
        ),
        invoiceValueCents: $checkedConvert(
          'invoiceValueCents',
          (v) => (v as num).toInt(),
        ),
        pendingInvoiceCents: $checkedConvert(
          'pendingInvoiceCents',
          (v) => (v as num).toInt(),
        ),
        paidInvoiceCents: $checkedConvert(
          'paidInvoiceCents',
          (v) => (v as num).toInt(),
        ),
        approvedInvoiceCents: $checkedConvert(
          'approvedInvoiceCents',
          (v) => (v as num).toInt(),
        ),
      );
      return val;
    });
