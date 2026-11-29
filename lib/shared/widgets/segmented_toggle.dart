import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// A pill with one segment selected. It fills the available width, or only
/// takes what its labels need when the width is unbounded (inside a `Row`).
class SegmentedToggle<T> extends StatelessWidget {
  const SegmentedToggle({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.counts,
  });

  /// Each value and its label, in display order.
  final Map<T, String> segments;
  final T value;
  final ValueChanged<T> onChanged;

  /// Optional badge number after a label.
  final Map<T, int>? counts;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final fill = constraints.hasBoundedWidth;
        return Material(
          color: colors.surfaceMuted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
            side: BorderSide(color: colors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Row(
              mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
              children: [
                for (final entry in segments.entries)
                  if (fill)
                    Expanded(child: _segment(context, entry.key, entry.value))
                  else
                    _segment(context, entry.key, entry.value),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _segment(BuildContext context, T key, String label) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final selected = key == value;
    final count = counts?[key];
    final radius = BorderRadius.circular(AppRadius.button - 2);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.segmentSelected : Colors.transparent,
        elevation: selected ? 1 : 0,
        shadowColor: Colors.black26,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => onChanged(key),
          child: Container(
            constraints: const BoxConstraints(minHeight: 42, minWidth: 52),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            // Keeps the segment as tight as its content when not filling.
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: selected ? colors.text : colors.textMuted,
                    ),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: selected ? colors.accent : colors.border,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Text(
                      '$count',
                      style: textTheme.labelSmall?.copyWith(
                        color: selected ? colors.onAccent : colors.textMuted,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
