import 'package:aadyaa/presentation/utils/app_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../../../core/config/map_config.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../domain/entities/device/device_entity.dart';
import '../../../../domain/utils/alert_device_matcher.dart';

import '../../../themes/colors.dart';
import '../../../utils/colour_util.dart';
import '../../../widgets/app_surfaces.dart'; // AppCard
import '../../../widgets/device_map_marker.dart';
import '../../../themes/app_tokens.dart';

/// Overview map for the device list: one avatar marker per device that has a
/// valid (non-zero) location. The camera always fits all markers.
class DevicesOverviewMap extends StatefulWidget {
  final List<DeviceEntity> devices;
  final List allAlerts;
  final ValueChanged<DeviceEntity> onDeviceTap;
  final double heightFactor;

  const DevicesOverviewMap({
    super.key,
    required this.devices,
    required this.allAlerts,
    required this.onDeviceTap,
    this.heightFactor = 0.35,
  });

  @override
  State<DevicesOverviewMap> createState() => _DevicesOverviewMapState();
}

class _DevicesOverviewMapState extends State<DevicesOverviewMap> {
  static const _fitPadding = EdgeInsets.fromLTRB(48, 64, 48, 48);
  static const _maxFitZoom = 16.0;

  late final MapController _mapController;
  late final TileProvider _tileProvider;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _tileProvider = sl<TileProvider>();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  /// Has a location AND it's not the 0,0 "no fix" placeholder.
  static bool _isPlottable(DeviceEntity d) =>
      d.hasLocation && !(d.latitude == 0 && d.longitude == 0);

  List<DeviceEntity> get _plottable =>
      widget.devices.where(_isPlottable).toList();

  List<LatLng> _positions(List<DeviceEntity> ds) =>
      ds.map((d) => LatLng(d.latitude!, d.longitude!)).toList();

  CameraFit _fitFor(List<LatLng> points) => CameraFit.bounds(
    bounds: LatLngBounds.fromPoints(points),
    padding: _fitPadding,
    maxZoom: _maxFitZoom, // keeps a single device from zooming to max
  );

  @override
  void didUpdateWidget(covariant DevicesOverviewMap old) {
    super.didUpdateWidget(old);
    final before = _positions(old.devices.where(_isPlottable).toList());
    final after = _positions(_plottable);
    // Refit only when positions actually changed (refresh, live updates...)
    if (after.isNotEmpty && !listEquals(before, after)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _mapController.fitCamera(_fitFor(after));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final devices = _plottable;
    if (devices.isEmpty) return const SizedBox.shrink();

    final points = _positions(devices);
    final height = MediaQuery.sizeOf(context).height * widget.heightFactor;

    return AppCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: AppRadius.lgAll,
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              // MAP
              Positioned.fill(
                child: RepaintBoundary(
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCameraFit: _fitFor(points),
                      interactionOptions: const InteractionOptions(
                        flags:
                            InteractiveFlag.drag |
                            InteractiveFlag.pinchZoom |
                            InteractiveFlag.doubleTapZoom,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: MapConfig.tileUrlTemplate,
                        userAgentPackageName: MapConfig.userAgentPackageName,
                        tileProvider: _tileProvider,
                      ),
                      MarkerLayer(
                        markers: [
                          for (final d in devices)
                            DeviceMapMarker.marker(
                              point: LatLng(d.latitude!, d.longitude!),
                              name: d.displayOwnerName,
                              photoUrl: d.displayProfilePhoto,
                              color: deviceSeverityColor(
                                alertsForDevice(d, widget.allAlerts.cast()),
                              ),
                              onTap: () => widget.onDeviceTap(d),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // SOFT TOP FADE (helps the pill/button stand out on busy tiles)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 56,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.18),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // BOTTOM RIGHT: SHOW ALL
              Positioned(
                bottom: AppSpacing.sm,
                right: AppSpacing.sm,
                child: _MapRoundButton(
                  icon: AppIcons.recenterDevice,
                  tooltip: 'Show all devices',
                  onTap: () => _mapController.fitCamera(_fitFor(points)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapRoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _MapRoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface(context).withValues(alpha: 0.92),
        shape: const CircleBorder(),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 20, color: AppColors.primary(context)),
          ),
        ),
      ),
    );
  }
}
