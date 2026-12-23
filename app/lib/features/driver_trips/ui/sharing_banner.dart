import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatting.dart';
import '../../../core/location/location_service.dart';
import '../state/location_sharing_controller.dart';

/// Tells the driver whether the guest can see them right now. Hidden between trips.
class SharingBanner extends ConsumerWidget {
  const SharingBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(locationSharingProvider)) {
      SharingOff() => const SizedBox.shrink(),
      SharingOn(:final lastSentAt, :final sendFailed) => _Banner(
        background: const Color(0xFFD7F2E1),
        foreground: const Color(0xFF0B4D2C),
        icon: sendFailed ? Icons.sync_problem : Icons.my_location,
        title: 'Sharing location',
        detail: switch ((sendFailed, lastSentAt)) {
          (true, _) => 'The last update could not be sent. Trying again.',
          (false, null) => 'Finding your position…',
          (false, final time?) => 'Last sent at ${formatClock(time)}',
        },
      ),
      SharingBlocked(:final reason) => _blocked(context, ref, reason),
    };
  }

  Widget _blocked(BuildContext context, WidgetRef ref, LocationAccess reason) {
    final colors = Theme.of(context).colorScheme;
    final canAsk = reason == LocationAccess.denied;
    return _Banner(
      background: colors.errorContainer,
      foreground: colors.onErrorContainer,
      icon: Icons.location_off,
      title: 'The guest cannot see you',
      detail: reason == LocationAccess.serviceOff
          ? 'Location is switched off on this phone.'
          : 'This app is not allowed to use your location.',
      actionLabel: canAsk ? 'Allow' : 'Settings',
      onAction: () => canAsk
          ? ref.read(locationSharingProvider.notifier).askAgain()
          : ref.read(locationServiceProvider).openSettings(reason),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.background,
    required this.foreground,
    required this.icon,
    required this.title,
    required this.detail,
    this.actionLabel,
    this.onAction,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
  final String title;
  final String detail;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      child: ListTile(
        iconColor: foreground,
        textColor: foreground,
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(detail),
        trailing: actionLabel == null
            ? null
            : TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ),
    );
  }
}
