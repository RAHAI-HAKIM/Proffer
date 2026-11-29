import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import 'status_chip.dart';

/// Chips that wrap onto more lines, with at most one selected.
class ChoiceChipsRow<T> extends StatelessWidget {
  const ChoiceChipsRow({
    super.key,
    required this.options,
    required this.value,
    required this.display,
    required this.onChanged,
    this.selectedTone = ChipTone.lime,
  });

  final List<T> options;
  final T? value;

  /// The text shown for an option.
  final String Function(T) display;
  final ValueChanged<T> onChanged;

  /// Colours of the selected chip. The "Quick select" row uses `success`.
  final ChipTone selectedTone;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [for (final option in options) _chip(context, option)],
  );

  Widget _chip(BuildContext context, T option) {
    final colors = context.colors;
    final selected = option == value;
    final (selectedBackground, selectedForeground) = chipColors(
      colors,
      selectedTone,
    );
    final foreground = selected ? selectedForeground : colors.textMuted;
    final radius = BorderRadius.circular(AppRadius.chip);

    return Semantics(
      button: true,
      selected: selected,
      // Its own Material, so the chip's background scrolls and clips with it.
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => onChanged(option),
          borderRadius: radius,
          // The padding brings the tap target up to 48.
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Ink(
              decoration: BoxDecoration(
                color: selected ? selectedBackground : colors.input,
                borderRadius: radius,
                border: Border.all(
                  color: !selected
                      ? colors.border
                      : selectedTone == ChipTone.lime
                      ? selectedBackground
                      : selectedForeground,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                child: Text(
                  display(option),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: foreground,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
