import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_map.dart';
import '../data/tracked_booking.dart';

/// Pickup, drop and the driver, who glides from one update to the next.
class TrackingMap extends StatefulWidget {
  const TrackingMap({required this.booking, super.key});

  final TrackedBooking booking;

  @override
  State<TrackingMap> createState() => _TrackingMapState();
}

class _TrackingMapState extends State<TrackingMap> {
  final _map = MapController();

  LatLng? get _driver => widget.booking.lastLocation?.position;

  CameraFit get _fitEverything => CameraFit.coordinates(
    coordinates: [
      widget.booking.pickup.position,
      widget.booking.drop.position,
      ?_driver,
    ],
    padding: const EdgeInsets.fromLTRB(48, 72, 48, 48),
    maxZoom: 16,
  );

  @override
  void didUpdateWidget(TrackingMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Leaves the guest's own zoom alone unless the driver has gone off the map.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final driver = _driver;
      if (!mounted || driver == null) return;
      if (!_map.camera.visibleBounds.contains(driver)) _showEverything();
    });
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _showEverything() => _map.fitCamera(_fitEverything);

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    return Stack(
      children: [
        AppMap(
          controller: _map,
          options: MapOptions(
            initialCameraFit: _fitEverything,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          layers: [
            MarkerLayer(
              markers: [
                pinMarker(
                  booking.pickup.position,
                  icon: Icons.person_pin_circle,
                  color: pickupColor,
                ),
                pinMarker(
                  booking.drop.position,
                  icon: Icons.location_on,
                  color: dropColor,
                ),
              ],
            ),
            if (_driver case final driver?)
              TweenAnimationBuilder<LatLng>(
                tween: _LatLngTween(end: driver),
                duration: const Duration(seconds: 1),
                builder: (_, position, _) => MarkerLayer(
                  markers: [
                    Marker(
                      point: position,
                      width: 44,
                      height: 44,
                      child: const _CarIcon(),
                    ),
                  ],
                ),
              ),
          ],
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: FloatingActionButton.small(
            tooltip: 'Show the whole trip',
            onPressed: _showEverything,
            child: const Icon(Icons.zoom_out_map),
          ),
        ),
      ],
    );
  }
}

class _CarIcon extends StatelessWidget {
  const _CarIcon();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(blurRadius: 6, color: Color(0x55000000))],
      ),
      child: Icon(Icons.directions_car, color: colors.onPrimary, size: 24),
    );
  }
}

class _LatLngTween extends Tween<LatLng> {
  _LatLngTween({required LatLng super.end});

  @override
  LatLng lerp(double t) => LatLng(
    begin!.latitude + (end!.latitude - begin!.latitude) * t,
    begin!.longitude + (end!.longitude - begin!.longitude) * t,
  );
}
