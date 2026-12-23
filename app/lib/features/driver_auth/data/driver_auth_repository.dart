import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/config/server_address.dart';
import 'driver_session.dart';

final driverAuthRepositoryProvider = Provider<DriverAuthRepository>(
  (ref) => DriverAuthRepository(
    ref.watch(guestApiProvider),
    ref.watch(serverAddressProvider),
  ),
);

class DriverAuthRepository {
  const DriverAuthRepository(this._api, this._baseUrl);

  final ApiClient _api;
  final String _baseUrl;

  Future<void> requestOtp(String phone) =>
      _api.post('/driver/otp/request', {'phone': phone}, (_) {});

  Future<DriverSession> verifyOtp(String phone, String code) => _api.post(
    '/driver/otp/verify',
    {'phone': phone, 'code': code},
    DriverSession.fromJson,
  );

  Future<void> signOut(String token) async {
    final api = ApiClient(baseUrl: _baseUrl, token: token);
    try {
      await api.post('/driver/sign-out', {}, (_) {});
    } finally {
      api.close();
    }
  }
}
