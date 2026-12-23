import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:driver_booking/core/api/api_client.dart';
import 'package:driver_booking/core/api/api_exception.dart';
import 'package:driver_booking/core/config/server_address.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers every request with one fixed reply, or with a connection failure.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.status, [this.body]);

  final int? status;
  final Object? body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (status == null) {
      throw DioException.connectionError(requestOptions: options, reason: '');
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status!,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  var signedOut = false;
  ApiClient client(int? status, [Object? body]) => ApiClient(
    baseUrl: 'http://test',
    onUnauthorized: () => signedOut = true,
    dio: Dio()..httpClientAdapter = _StubAdapter(status, body),
  );
  Matcher failsWith(String text) => throwsA(
    isA<ApiException>().having((e) => e.message, 'message', contains(text)),
  );

  setUp(() => signedOut = false);

  test('shows the first field message when a form is rejected', () {
    final api = client(400, {
      'error': {
        'code': 'validation_failed',
        'message': 'Some fields are missing or invalid.',
        'fields': [
          {'field': 'guestPhone', 'message': 'Enter a valid phone number.'},
        ],
      },
    });
    expect(api.get('/', (_) {}), failsWith('Enter a valid phone number.'));
  });

  test('explains when the server cannot be reached', () {
    expect(client(null).get('/', (_) {}), failsWith('Cannot reach the server'));
  });

  test('reports a reply in the wrong shape instead of crashing', () {
    expect(
      client(200, {'id': 'text'}).get('/', (json) => json['id'] as int),
      failsWith('unexpected reply'),
    );
  });

  test(
    'signals sign-out for a dead session, but not for a wrong OTP',
    () async {
      Map<String, Object> error(String code) => {
        'error': {'code': code, 'message': 'No'},
      };
      await expectLater(
        client(401, error('otp_invalid')).get('/', (_) {}),
        failsWith('No'),
      );
      expect(signedOut, isFalse);

      await expectLater(
        client(401, error('unauthorized')).get('/', (_) {}),
        failsWith('No'),
      );
      expect(signedOut, isTrue);
    },
  );

  test('server address accepts a bare host and rejects nonsense', () {
    expect(
      ServerAddress.normalize(' 192.168.1.5:3000/ '),
      'http://192.168.1.5:3000',
    );
    expect(ServerAddress.normalize('https://api.test'), 'https://api.test');
    expect(ServerAddress.normalize('ftp://x'), isNull);
    expect(ServerAddress.normalize(''), isNull);
  });
}
