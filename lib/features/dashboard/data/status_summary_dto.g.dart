// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'status_summary_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StatusSummaryDto _$StatusSummaryDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('StatusSummaryDto', json, ($checkedConvert) {
      final val = StatusSummaryDto(
        status: $checkedConvert('status', (v) => v as String),
        count: $checkedConvert('count', (v) => (v as num).toInt()),
        deliveryChargeCents: $checkedConvert(
          'deliveryChargeCents',
          (v) => (v as num).toInt(),
        ),
        ratio: $checkedConvert('ratio', (v) => (v as num).toDouble()),
      );
      return val;
    });
