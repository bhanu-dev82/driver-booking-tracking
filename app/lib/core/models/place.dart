import 'package:latlong2/latlong.dart';

import '../api/api_client.dart';

/// A pickup or drop point: coordinates plus a label people can read.
class Place {
  const Place({required this.position, required this.label});

  factory Place.fromJson(Json json) =>
      Place(position: latLngFromJson(json), label: json['label'] as String);

  final LatLng position;
  final String label;

  Json toJson() => {
    'latitude': position.latitude,
    'longitude': position.longitude,
    'label': label,
  };
}

LatLng latLngFromJson(Json json) => LatLng(
  (json['latitude'] as num).toDouble(),
  (json['longitude'] as num).toDouble(),
);
