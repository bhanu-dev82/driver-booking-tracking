import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import 'preferences.dart';

/// 10.0.2.2 is how an Android emulator reaches the computer it runs on.
/// Override it with `--dart-define=API_BASE_URL=...` or on the start screen.
const _defaultAddress = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:3000',
);
const _key = 'server_address';

final serverAddressProvider = NotifierProvider<ServerAddress, String>(
  ServerAddress.new,
);

class ServerAddress extends Notifier<String> {
  @override
  String build() =>
      ref.watch(preferencesProvider).getString(_key) ?? _defaultAddress;

  /// Accepts `192.168.1.5:3000` or a full URL. Returns null if it is not an address.
  static String? normalize(String input) {
    var text = input.trim();
    if (text.isEmpty) return null;
    if (!text.contains('://')) text = 'http://$text';
    final uri = Uri.tryParse(text);
    if (uri == null ||
        uri.host.isEmpty ||
        !uri.isScheme('http') && !uri.isScheme('https')) {
      return null;
    }
    return uri.origin;
  }

  /// Saves the address only if a server answers there. Throws an ApiException if not.
  Future<void> connect(String address) async {
    final client = ApiClient(baseUrl: address);
    try {
      await client.get('/health', (_) {});
    } finally {
      client.close();
    }
    await ref.read(preferencesProvider).setString(_key, address);
    state = address;
  }
}

/// For guest endpoints, which need no sign-in.
final guestApiProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(baseUrl: ref.watch(serverAddressProvider));
  ref.onDispose(client.close);
  return client;
});
