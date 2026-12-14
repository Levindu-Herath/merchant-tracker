import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../orders/domain/order_status.dart';
import '../../domain/geo_point.dart';
import '../../domain/route_geometry.dart';
import '../../domain/tracking.dart';

/// The OpenStreetMap map: route, stops and the rider.
///
/// The travelled part of the route is solid primary, the rest a lighter
/// dashed line. For an order on the road, the rider drifts along the route
/// toward the next checkpoint over [simulationDuration], and the map says
/// the position is simulated.
class TrackingMap extends StatefulWidget {
  /// Creates the map.
  const TrackingMap({
    super.key,
    required this.tracking,
    required this.status,
    this.bottomInset = 0,
    this.tileProvider,
    this.simulationDuration = const Duration(seconds: 60),
  });

  /// The route and checkpoints.
  final Tracking tracking;

  /// The order's live status, which decides how the rider moves.
  final OrderStatus status;

  /// Height covered by the bottom sheet, kept clear when fitting the route.
  final double bottomInset;

  /// Where tiles come from. Null uses OpenStreetMap over the network;
  /// tests pass one that needs no network.
  final TileProvider? tileProvider;

  /// How long the simulated drift takes.
  final Duration simulationDuration;

  /// OpenStreetMap's standard tiles. Their policy asks for a real user
  /// agent and a visible attribution.
  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Sent with every tile request, as the OSM tile policy requires.
  static const userAgentPackageName = 'com.levindu.merchant_tracker';

  /// The attribution OSM requires.
  static const attribution = '© OpenStreetMap contributors';

  /// Shown while the rider position is simulated.
  static const simulatedLabel = 'Position simulated for the demo';

  /// Key of the rider marker, for tests.
  static const riderKey = Key('tracking_rider');

  @override
  State<TrackingMap> createState() => _TrackingMapState();
}

class _TrackingMapState extends State<TrackingMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: widget.simulationDuration,
  );
  late final Animation<double> _eased = CurvedAnimation(
    parent: _drift,
    curve: Curves.easeInOut,
  );

  late List<HubStop> _hubs;
  late double _start;
  late double _target;

  @override
  void initState() {
    super.initState();
    _plan();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startOrStop();
  }

  @override
  void didUpdateWidget(TrackingMap old) {
    super.didUpdateWidget(old);
    if (old.tracking != widget.tracking || old.status != widget.status) {
      _plan();
      _drift.reset();
      _startOrStop();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  RiderMotion get _motion => riderMotionFor(widget.status);

  /// Works out where the rider starts and, when moving, where it drifts to.
  void _plan() {
    final tracking = widget.tracking;
    _hubs = hubStops(tracking);
    _start = switch (_motion) {
      RiderMotion.arrived => 1,
      RiderMotion.moving || RiderMotion.holding => tracking.riderProgress,
    };
    _target = _motion == RiderMotion.moving
        ? simulatedTarget(_start, [
            for (final hub in _hubs) fractionAlong(tracking.route, hub.point),
            1,
          ])
        : _start;
  }

  void _startOrStop() {
    // Respect the system's reduce-motion setting.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_motion == RiderMotion.moving && !reduceMotion && _target > _start) {
      if (!_drift.isAnimating && !_drift.isCompleted) _drift.forward();
    } else {
      _drift.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tracking = widget.tracking;
    final route = [for (final p in tracking.route) _latLng(p)];
    final simulated = _motion == RiderMotion.moving;
    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCameraFit: route.length > 1
                ? CameraFit.coordinates(
                    coordinates: route,
                    padding: EdgeInsets.fromLTRB(
                      AppSizes.mapFitPadding,
                      AppSizes.mapFitPadding * 2,
                      AppSizes.mapFitPadding,
                      AppSizes.mapFitPadding + widget.bottomInset,
                    ),
                  )
                : null,
            initialCenter: _latLng(tracking.riderPosition),
            initialZoom: 12,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: TrackingMap.tileUrl,
              userAgentPackageName: TrackingMap.userAgentPackageName,
              tileProvider: widget.tileProvider,
            ),
            AnimatedBuilder(
              animation: _eased,
              builder: (context, _) {
                final fraction = _start + (_target - _start) * _eased.value;
                final split = splitRoute(tracking.route, fraction);
                final rider = _motion == RiderMotion.arrived
                    ? tracking.destination.point
                    : _motion == RiderMotion.holding
                    ? tracking.riderPosition
                    : pointAt(tracking.route, fraction) ??
                          tracking.riderPosition;
                return Stack(
                  children: [
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: [for (final p in split.remaining) _latLng(p)],
                          color: AppColors.primaryLight,
                          strokeWidth: AppSizes.routeWidth,
                          pattern: StrokePattern.dashed(
                            segments: AppSizes.routeDash,
                          ),
                        ),
                        Polyline(
                          points: [for (final p in split.travelled) _latLng(p)],
                          color: AppColors.primary,
                          strokeWidth: AppSizes.routeWidth,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        _pin(
                          tracking.origin.point,
                          Icons.storefront,
                          AppColors.accent,
                          'Pickup: ${tracking.origin.name}',
                        ),
                        for (final hub in _hubs)
                          _pin(
                            hub.point,
                            Icons.warehouse_outlined,
                            AppColors.warning,
                            hub.name,
                          ),
                        _pin(
                          tracking.destination.point,
                          Icons.home_outlined,
                          AppColors.success,
                          'Customer: ${tracking.destination.name}',
                        ),
                        Marker(
                          point: _latLng(rider),
                          width: AppSizes.riderMarker,
                          height: AppSizes.riderMarker,
                          child: const _RiderMarker(key: TrackingMap.riderKey),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            // Top right: the sheet covers the bottom, and OSM requires the
            // attribution to stay visible.
            SimpleAttributionLayer.singleLink(
              text: TrackingMap.attribution,
              backgroundColor: AppColors.surface,
              alignment: Alignment.topRight,
            ),
          ],
        ),
        if (simulated)
          const Positioned(
            top: AppSpacing.md,
            left: AppSpacing.md,
            child: _SimulatedBadge(),
          ),
      ],
    );
  }

  Marker _pin(GeoPoint point, IconData icon, Color color, String label) =>
      Marker(
        point: _latLng(point),
        width: AppSizes.mapPin,
        height: AppSizes.mapPin,
        child: Tooltip(
          message: label,
          child: Semantics(
            label: label,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
                boxShadow: AppShadows.card,
              ),
              child: Icon(icon, color: color, size: AppSizes.inlineIcon),
            ),
          ),
        ),
      );

  static LatLng _latLng(GeoPoint p) => LatLng(p.lat, p.lng);
}

class _RiderMarker extends StatelessWidget {
  const _RiderMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Rider',
      child: const DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          boxShadow: AppShadows.card,
        ),
        child: Icon(
          Icons.two_wheeler,
          color: AppColors.onPrimary,
          size: AppSizes.inlineIcon,
        ),
      ),
    );
  }
}

class _SimulatedBadge extends StatelessWidget {
  const _SimulatedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.chip),
        boxShadow: AppShadows.card,
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.info_outline,
            size: AppSizes.inlineIcon,
            color: AppColors.textSecondary,
          ),
          SizedBox(width: AppSpacing.xs),
          Text(TrackingMap.simulatedLabel, style: AppTextStyles.caption),
        ],
      ),
    );
  }
}
