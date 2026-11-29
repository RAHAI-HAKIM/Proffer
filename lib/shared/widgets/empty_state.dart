import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// A centred message for a list with nothing to show.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
    child: Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: context.colors.textMuted),
      ),
    ),
  );
}
