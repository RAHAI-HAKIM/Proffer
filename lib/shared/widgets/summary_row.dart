import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// A muted label on the left and a bold value on the right.
class SummaryRow extends StatelessWidget {
  const SummaryRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: context.colors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(value, style: textTheme.titleSmall),
        ],
      ),
    );
  }
}
