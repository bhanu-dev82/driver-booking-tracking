/// A failed request, with a [message] that is ready to show to the user.
class ApiException implements Exception {
  const ApiException(this.message, {this.code, this.statusCode});

  final String message;

  /// The backend's error code, such as `trip_not_active`. Null if it never replied.
  final String? code;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401 && code == 'unauthorized';

  @override
  String toString() => message;
}

/// Turns any error into one line of text for the screen.
String messageFor(Object error) => error is ApiException
    ? error.message
    : 'Something went wrong. Please try again.';
