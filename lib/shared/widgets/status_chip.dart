import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

enum ChipTone { lime, neutral, warning, danger, success }

/// The background and text colours of a [ChipTone].
(Color background, Color foreground) chipColors(
  AppColors colors,
  ChipTone tone,
) => switch (tone) {
  ChipTone.lime => (colors.accent, colors.onAccent),
  ChipTone.neutral => (colors.surfaceSoft, colors.textMuted),
  ChipTone.warning => (colors.warningBg, colors.warning),
  ChipTone.danger => (colors.dangerBg, colors.danger),
  ChipTone.success => (colors.successBg, colors.success),
};

/// A small, non-interactive label such as "Qualified" or "Partially paid".
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.tone});

  final String label;
  final ChipTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = chipColors(context.colors, tone);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: foreground, letterSpacing: 0),
        ),
      ),
    );
  }
}
