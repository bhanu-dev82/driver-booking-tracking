import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatting.dart';
import '../state/sign_in_controller.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final controller = ref.read(signInControllerProvider.notifier);
    if (ref.read(signInControllerProvider).phone == null) {
      controller.sendCode(_phone.text.trim());
    } else {
      controller.verify(_code.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signInControllerProvider);
    final controller = ref.read(signInControllerProvider.notifier);
    final theme = Theme.of(context);
    final phone = state.phone;

    return Scaffold(
      appBar: AppBar(title: const Text('Driver sign-in')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              phone == null
                  ? 'Enter the phone number registered with your driver account.'
                  : 'Enter the 6-digit code printed in the backend server log for $phone.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            if (phone == null)
              TextFormField(
                key: const ValueKey('phone'),
                controller: _phone,
                autofocus: true,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (value) =>
                    isValidPhone(value!) ? null : 'Enter a valid phone number.',
                onChanged: (_) => controller.clearError(),
                onFieldSubmitted: (_) => _submit(),
              )
            else
              TextFormField(
                key: const ValueKey('code'),
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 28, letterSpacing: 10),
                decoration: const InputDecoration(
                  labelText: 'Code',
                  counterText: '',
                ),
                validator: (value) =>
                    value!.length == 6 ? null : 'Enter the 6-digit code.',
                onChanged: (_) => controller.clearError(),
                onFieldSubmitted: (_) => _submit(),
              ),
            if (state.error case final error?) ...[
              const SizedBox(height: 12),
              Text(error, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: state.busy ? null : _submit,
              child: Text(switch ((state.busy, phone)) {
                (true, _) => 'Please wait…',
                (false, null) => 'Send code',
                (false, _) => 'Sign in',
              }),
            ),
            if (phone != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: state.busy ? null : () => controller.sendCode(phone),
                child: const Text('Send a new code'),
              ),
              TextButton(
                onPressed: state.busy
                    ? null
                    : () {
                        _code.clear();
                        controller.changeNumber();
                      },
                child: const Text('Use another number'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
