import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/session_controller.dart';
import 'sign_in_screen.dart';

/// Shows [child] to a signed-in driver and the sign-in screen to anyone else.
class DriverGate extends ConsumerWidget {
  const DriverGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    if (session.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return session.value == null ? const SignInScreen() : child;
  }
}
