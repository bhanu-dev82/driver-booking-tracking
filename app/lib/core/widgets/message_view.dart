import 'package:material_ui/material_ui.dart';

/// Fills a screen that has nothing to show: an empty list, or an error with a retry.
class MessageView extends StatelessWidget {
  const MessageView({
    required this.icon,
    required this.title,
    this.detail,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  const MessageView.error({
    required String message,
    required VoidCallback onRetry,
    Key? key,
  }) : this(
         icon: Icons.cloud_off_outlined,
         title: message,
         actionLabel: 'Try again',
         onAction: onRetry,
         key: key,
       );

  final IconData icon;
  final String title;
  final String? detail;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (detail case final detail?) ...[
              const SizedBox(height: 8),
              Text(detail, textAlign: TextAlign.center),
            ],
            if (actionLabel case final label?) ...[
              const SizedBox(height: 24),
              FilledButton(onPressed: onAction, child: Text(label)),
            ],
          ],
        ),
      ),
    );
  }
}
