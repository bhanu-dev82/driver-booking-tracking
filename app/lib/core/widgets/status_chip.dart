import 'package:material_ui/material_ui.dart';

import '../models/trip_status.dart';

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final TripStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (status) {
      TripStatus.completed => (
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
      TripStatus.requested => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      _ when status.isActive => (colors.primary, colors.onPrimary),
      _ => (colors.primaryContainer, colors.onPrimaryContainer),
    };
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Text(
          status.label,
          style: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
