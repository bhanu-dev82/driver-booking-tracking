import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/config/server_address.dart';

/// Lets one APK work on an emulator, or on a phone on the same Wi-Fi as the backend.
class ServerAddressDialog extends ConsumerStatefulWidget {
  const ServerAddressDialog({super.key});

  @override
  ConsumerState<ServerAddressDialog> createState() =>
      _ServerAddressDialogState();
}

class _ServerAddressDialogState extends ConsumerState<ServerAddressDialog> {
  late final _address = TextEditingController(
    text: ref.read(serverAddressProvider),
  );
  bool _checking = false;
  String? _error;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final address = ServerAddress.normalize(_address.text);
    if (address == null) {
      setState(() => _error = 'Enter an address such as 192.168.1.5:3000.');
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      await ref.read(serverAddressProvider.notifier).connect(address);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = error.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Server address'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'On an emulator use 10.0.2.2:3000. On a phone use the IP address '
            'of the computer that runs the backend.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _address,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: 'Address',
              errorText: _error,
              errorMaxLines: 3,
            ),
            onSubmitted: (_) => _connect(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _checking ? null : _connect,
          child: Text(_checking ? 'Connecting…' : 'Connect'),
        ),
      ],
    );
  }
}
