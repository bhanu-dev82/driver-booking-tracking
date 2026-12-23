import 'package:material_ui/material_ui.dart';

import '../models/place.dart';
import 'app_map.dart';

/// Pickup above drop, each with its coloured icon.
class PlaceLines extends StatelessWidget {
  const PlaceLines({required this.pickup, required this.drop, super.key});

  final Place pickup;
  final Place drop;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _line(context, Icons.trip_origin, pickupColor, 'Pickup', pickup.label),
        const SizedBox(height: 12),
        _line(context, Icons.location_on, dropColor, 'Drop', drop.label),
      ],
    );
  }

  Widget _line(
    BuildContext context,
    IconData icon,
    Color color,
    String title,
    String label,
  ) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.labelMedium),
              Text(
                label,
                style: text.bodyMedium,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
