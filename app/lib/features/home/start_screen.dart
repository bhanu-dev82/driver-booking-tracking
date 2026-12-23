import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/server_address.dart';
import 'server_address_dialog.dart';

class StartScreen extends ConsumerWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
          children: [
            Icon(Icons.local_taxi, size: 72, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              'Driver Booking',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Book a driver and follow the trip live.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 40),
            _RoleCard(
              icon: Icons.person_outline,
              title: "I'm a guest",
              subtitle: 'Book a driver',
              onTap: () => context.push('/book'),
            ),
            const SizedBox(height: 12),
            _RoleCard(
              icon: Icons.location_searching,
              title: 'Track my booking',
              subtitle: 'Use your tracking token',
              onTap: () => context.push('/track'),
            ),
            const SizedBox(height: 12),
            _RoleCard(
              icon: Icons.drive_eta_outlined,
              title: "I'm a driver",
              subtitle: 'See and run my trips',
              onTap: () => context.push('/driver'),
            ),
            const SizedBox(height: 32),
            TextButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const ServerAddressDialog(),
              ),
              icon: const Icon(Icons.dns_outlined, size: 18),
              label: Text('Server: ${ref.watch(serverAddressProvider)}'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 12,
        ),
        leading: Icon(icon, size: 32, color: theme.colorScheme.primary),
        title: Text(title, style: theme.textTheme.titleLarge),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
