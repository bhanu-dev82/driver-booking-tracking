import '../../../core/api/api_client.dart';

/// A signed-in driver and the token that proves it.
class DriverSession {
  const DriverSession({
    required this.token,
    required this.name,
    required this.vehicleNumber,
  });

  factory DriverSession.fromJson(Json json) {
    final driver = json['driver'] as Json;
    return DriverSession(
      token: json['token'] as String,
      name: driver['name'] as String,
      vehicleNumber: driver['vehicleNumber'] as String,
    );
  }

  final String token;
  final String name;
  final String vehicleNumber;

  Json toJson() => {
    'token': token,
    'driver': {'name': name, 'vehicleNumber': vehicleNumber},
  };
}
