import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// OpenStreetMap tiles with the attribution their licence asks for.
class AppMap extends StatelessWidget {
  const AppMap({
    required this.options,
    this.controller,
    this.layers = const [],
    super.key,
  });

  final MapOptions options;
  final MapController? controller;
  final List<Widget> layers;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: options,
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'driver_booking_app',
          maxNativeZoom: 19,
        ),
        ...layers,
        const Align(
          alignment: Alignment.bottomLeft,
          child: ColoredBox(
            color: Color(0xCCFFFFFF),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                '© OpenStreetMap contributors',
                style: TextStyle(fontSize: 11, color: Color(0xFF333333)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A pin whose tip touches [point].
Marker pinMarker(LatLng point, {required IconData icon, required Color color}) {
  return Marker(
    point: point,
    width: 44,
    height: 44,
    alignment: Alignment.topCenter,
    child: Icon(icon, size: 44, color: color),
  );
}

const pickupColor = Color(0xFF1B7F4B);
const dropColor = Color(0xFFC62828);
