import 'package:flutter/material.dart';

import '../../../../app/theme/text_styles.dart';

/// The one-time explanation shown before the system permission prompt.
class PushPrimerDialog extends StatelessWidget {
  /// Creates the dialog.
  const PushPrimerDialog({super.key});

  /// Key of the Continue button, for tests.
  static const continueKey = Key('push_primer_continue');

  /// Shows the dialog on [context]'s navigator and completes when it
  /// closes, however it closes.
  static Future<void> show(BuildContext context) => showDialog<void>(
    context: context,
    builder: (_) => const PushPrimerDialog(),
  );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.notifications_active_outlined),
      title: const Text('Get order updates', style: AppTextStyles.title),
      content: const Text(
        "We'll tell you when an order's status changes, like when it's out "
        'for delivery. Your phone will ask you next.',
        style: AppTextStyles.body,
      ),
      actions: [
        TextButton(
          key: continueKey,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Continue'),
        ),
      ],
    );
  }
}
