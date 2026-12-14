// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tracking_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

GeoPointDto _$GeoPointDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('GeoPointDto', json, ($checkedConvert) {
      final val = GeoPointDto(
        lat: $checkedConvert('lat', (v) => (v as num).toDouble()),
        lng: $checkedConvert('lng', (v) => (v as num).toDouble()),
      );
      return val;
    });

TrackingPlaceDto _$TrackingPlaceDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('TrackingPlaceDto', json, ($checkedConvert) {
      final val = TrackingPlaceDto(
        name: $checkedConvert('name', (v) => v as String),
        lat: $checkedConvert('lat', (v) => (v as num).toDouble()),
        lng: $checkedConvert('lng', (v) => (v as num).toDouble()),
      );
      return val;
    });

RiderDto _$RiderDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('RiderDto', json, ($checkedConvert) {
      final val = RiderDto(name: $checkedConvert('name', (v) => v as String?));
      return val;
    });

TrackingCheckpointDto _$TrackingCheckpointDtoFromJson(
  Map<String, dynamic> json,
) => $checkedCreate('TrackingCheckpointDto', json, ($checkedConvert) {
  final val = TrackingCheckpointDto(
    status: $checkedConvert('status', (v) => v as String),
    label: $checkedConvert('label', (v) => v as String),
    at: $checkedConvert('at', (v) => DateTime.parse(v as String)),
    lat: $checkedConvert('lat', (v) => (v as num).toDouble()),
    lng: $checkedConvert('lng', (v) => (v as num).toDouble()),
  );
  return val;
});

TrackingDto _$TrackingDtoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('TrackingDto', json, ($checkedConvert) {
      final val = TrackingDto(
        route: $checkedConvert(
          'route',
          (v) => (v as List<dynamic>)
              .map((e) => GeoPointDto.fromJson(e as Map<String, dynamic>))
              .toList(),
        ),
        origin: $checkedConvert(
          'origin',
          (v) => TrackingPlaceDto.fromJson(v as Map<String, dynamic>),
        ),
        destination: $checkedConvert(
          'destination',
          (v) => TrackingPlaceDto.fromJson(v as Map<String, dynamic>),
        ),
        riderProgress: $checkedConvert(
          'riderProgress',
          (v) => (v as num).toDouble(),
        ),
        riderPosition: $checkedConvert(
          'riderPosition',
          (v) => GeoPointDto.fromJson(v as Map<String, dynamic>),
        ),
        checkpoints: $checkedConvert(
          'checkpoints',
          (v) => (v as List<dynamic>)
              .map(
                (e) =>
                    TrackingCheckpointDto.fromJson(e as Map<String, dynamic>),
              )
              .toList(),
        ),
        rider: $checkedConvert(
          'rider',
          (v) =>
              v == null ? null : RiderDto.fromJson(v as Map<String, dynamic>),
        ),
        eta: $checkedConvert(
          'eta',
          (v) => v == null ? null : DateTime.parse(v as String),
        ),
      );
      return val;
    });
