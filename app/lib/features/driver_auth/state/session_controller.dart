import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/config/server_address.dart';
import '../data/driver_auth_repository.dart';
import '../data/driver_session.dart';
import '../data/session_storage.dart';

/// The signed-in driver, or null.
final sessionControllerProvider =
    AsyncNotifierProvider<SessionController, DriverSession?>(
      SessionController.new,
    );

class SessionController extends AsyncNotifier<DriverSession?> {
  @override
  Future<DriverSession?> build() => ref.watch(sessionStorageProvider).read();

  Future<void> signIn(DriverSession session) async {
    await ref.read(sessionStorageProvider).write(session);
    state = AsyncData(session);
  }

  Future<void> signOut() async {
    final token = state.value?.token;
    await expire();
    if (token == null) return;
    try {
      await ref.read(driverAuthRepositoryProvider).signOut(token);
    } on ApiException {
      // Already signed out on this phone. The backend drops the token when it expires.
    }
  }

  /// Forgets the session on this phone, for example when the backend rejects the token.
  Future<void> expire() async {
    state = const AsyncData(null);
    await ref.read(sessionStorageProvider).clear();
  }
}

/// For driver endpoints. Sends the session token and signs out if it is refused.
final driverApiProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    baseUrl: ref.watch(serverAddressProvider),
    token: ref.watch(
      sessionControllerProvider.select((session) => session.value?.token),
    ),
    onUnauthorized: () => ref.read(sessionControllerProvider.notifier).expire(),
  );
  ref.onDispose(client.close);
  return client;
});
