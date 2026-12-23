import 'package:material_ui/material_ui.dart';

import '../../../core/formatting.dart';
import '../../../core/models/trip_status.dart';

/// Every step of the trip, with the time each one was reached.
class StatusTimeline extends StatelessWidget {
  const StatusTimeline({required this.current, required this.times, super.key});

  final TripStatus current;
  final Map<TripStatus, DateTime> times;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final status in TripStatus.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Icon(
                  status.index <= current.index
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color: status.index <= current.index
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    status.label,
                    style: status == current
                        ? const TextStyle(fontWeight: FontWeight.w700)
                        : null,
                  ),
                ),
                if (times[status] case final time?)
                  Text(formatClock(time), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
      ],
    );
  }
}
