import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/tracking_repository.dart';

class EnterTokenScreen extends ConsumerStatefulWidget {
  const EnterTokenScreen({super.key});

  @override
  ConsumerState<EnterTokenScreen> createState() => _EnterTokenScreenState();
}

class _EnterTokenScreenState extends ConsumerState<EnterTokenScreen> {
  final _form = GlobalKey<FormState>();
  late final _token = TextEditingController(
    text: ref.read(lastTrackingTokenProvider),
  );

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  void _track() {
    if (!_form.currentState!.validate()) return;
    context.push('/track/${Uri.encodeComponent(_token.text.trim())}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Track my booking')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Enter the tracking token from your booking confirmation. '
              'Your latest booking on this phone is filled in for you.',
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _token,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Tracking token',
                prefixIcon: Icon(Icons.key),
              ),
              validator: (value) =>
                  value!.trim().isEmpty ? 'Enter your tracking token.' : null,
              onFieldSubmitted: (_) => _track(),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _track, child: const Text('Track')),
          ],
        ),
      ),
    );
  }
}
