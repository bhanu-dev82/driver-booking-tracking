import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../data/driver_auth_repository.dart';
import 'session_controller.dart';

class SignInState {
  const SignInState({this.phone, this.busy = false, this.error});

  /// The number a code was sent to. Null while the driver still has to enter one.
  final String? phone;
  final bool busy;
  final String? error;
}

final signInControllerProvider =
    NotifierProvider.autoDispose<SignInController, SignInState>(
      SignInController.new,
    );

class SignInController extends Notifier<SignInState> {
  @override
  SignInState build() => const SignInState();

  /// Also used to send a new code. The backend limits how often that is possible.
  Future<void> sendCode(String phone) => _run(() async {
    await ref.read(driverAuthRepositoryProvider).requestOtp(phone);
    return SignInState(phone: phone);
  });

  Future<void> verify(String code) => _run(() async {
    final phone = state.phone!;
    final session = await ref
        .read(driverAuthRepositoryProvider)
        .verifyOtp(phone, code);
    await ref.read(sessionControllerProvider.notifier).signIn(session);
    return SignInState(phone: phone);
  });

  /// Removes an old error as soon as the driver starts to correct the input.
  void clearError() {
    if (state.error != null) state = SignInState(phone: state.phone);
  }

  void changeNumber() => state = const SignInState();

  Future<void> _run(Future<SignInState> Function() action) async {
    if (state.busy) return;
    final phone = state.phone;
    state = SignInState(phone: phone, busy: true);
    SignInState result;
    try {
      result = await action();
    } on ApiException catch (error) {
      result = SignInState(phone: phone, error: error.message);
    }
    if (ref.mounted) state = result;
  }
}
