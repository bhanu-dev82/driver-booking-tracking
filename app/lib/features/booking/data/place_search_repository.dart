import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/models/place.dart';

final placeSearchRepositoryProvider = Provider<PlaceSearchRepository>(
  (ref) => PlaceSearchRepository(),
);

/// Address search on OpenStreetMap's free Nominatim service.
/// Its rules allow one request a second and no search-as-you-type.
class PlaceSearchRepository {
  PlaceSearchRepository([Dio? dio])
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://nominatim.openstreetmap.org',
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
              headers: {'User-Agent': 'driver_booking_app/1.0'},
            ),
          );

  final Dio _dio;

  Future<List<Place>> search(String query) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/search',
        queryParameters: {'q': query, 'format': 'jsonv2', 'limit': 6},
      );
      return [
        for (final item in response.data!.cast<Json>())
          Place(
            position: LatLng(
              double.parse(item['lat'] as String),
              double.parse(item['lon'] as String),
            ),
            label: item['display_name'] as String,
          ),
      ];
    } on DioException {
      throw const ApiException(
        'Address search is not available. You can still move the map to choose.',
      );
    }
  }

  /// The address at [position], or its coordinates when no address can be found.
  Future<Place> describe(LatLng position) async {
    String? label;
    try {
      final response = await _dio.get<Json>(
        '/reverse',
        queryParameters: {
          'lat': position.latitude,
          'lon': position.longitude,
          'format': 'jsonv2',
        },
      );
      label = response.data?['display_name'] as String?;
    } on DioException {
      label = null;
    }
    return Place(position: position, label: label ?? formatPosition(position));
  }
}

String formatPosition(LatLng position) =>
    '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
